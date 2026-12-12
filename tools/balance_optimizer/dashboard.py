"""Local desktop dashboard. The search runs in a separate process."""
import json
from pathlib import Path
import queue
import subprocess
import sys
import threading
import tkinter as tk
from tkinter import filedialog, messagebox, ttk

from .optimizer import write_json
from .registry import ROOT, build_registry
from .validator import defaults, validate


class Dashboard:
    def __init__(self, window):
        self.window = window
        self.window.title("Beastbound Balance Optimizer")
        self.window.geometry("1080x740")
        self.theme = ttk.Style()
        self.theme.theme_use("clam")
        self.theme.configure("TFrame",background="#142531")
        self.theme.configure("TLabel",background="#142531",foreground="#e6f2f4")
        self.theme.configure("Title.TLabel",font=("Segoe UI",20,"bold"))
        self.process = None
        self.messages = queue.Queue()
        self.directory = tk.StringVar(value=str(ROOT/"work"/"balance-optimizer"))
        self.status = tk.StringVar(value="Pronto")
        self.registry = build_registry()
        main = ttk.Frame(window,padding=16)
        main.pack(fill="both",expand=True)
        ttk.Label(main,text="Beastbound Balance Optimizer",style="Title.TLabel").pack(anchor="w")
        bar = ttk.Frame(main)
        bar.pack(fill="x",pady=10)
        ttk.Entry(bar,textvariable=self.directory).pack(side="left",fill="x",expand=True)
        ttk.Button(bar,text="Pasta…",command=self.pick).pack(side="left",padx=4)
        ttk.Button(bar,text="Carregar JSON…",command=self.load).pack(side="left")
        ttk.Button(bar,text="Executar / Retomar",command=self.start).pack(side="left",padx=4)
        ttk.Button(bar,text="Interromper",command=self.stop).pack(side="left")
        pages = ttk.Notebook(main)
        pages.pack(fill="both",expand=True)
        config_page = ttk.Frame(pages,padding=8)
        pages.add(config_page,text="Configuração")
        self.config = self.textbox(config_page)
        self.config.insert("1.0",json.dumps(defaults(),ensure_ascii=False,indent=2))
        registry_page = ttk.Frame(pages,padding=8)
        pages.add(registry_page,text="Parâmetros")
        filters = ttk.Frame(registry_page)
        filters.pack(fill="x",pady=(0,8))
        self.search = tk.StringVar()
        ttk.Entry(filters,textvariable=self.search).pack(side="left",fill="x",expand=True)
        ttk.Button(filters,text="Liberar selecionados",command=lambda:self.set_locks(False)).pack(side="left",padx=4)
        ttk.Button(filters,text="Bloquear selecionados",command=lambda:self.set_locks(True)).pack(side="left")
        registry = self.grid = ttk.Treeview(registry_page,columns=("group","value","bounds","source"),show="tree headings")
        registry.heading("#0",text="Parâmetro")
        for key,label,width in (("group","Sistema",110),("value","Original",80),("bounds","Limites",105),("source","Arquivo",310)):
            registry.heading(key,text=label)
            registry.column(key,width=width)
        self.search.trace_add("write",lambda *_:self.render_parameters())
        self.render_parameters()
        scroll = ttk.Scrollbar(registry_page,command=registry.yview)
        scroll.pack(side="right",fill="y")
        registry.configure(yscrollcommand=scroll.set)
        registry.pack(fill="both",expand=True)
        report_page = ttk.Frame(pages,padding=8)
        pages.add(report_page,text="Resultados")
        report_bar = ttk.Frame(report_page)
        report_bar.pack(fill="x")
        ttk.Button(report_bar,text="Abrir resultados da pasta",command=self.results).pack(side="left")
        ttk.Button(report_bar,text="Exportar patch validado…",command=self.export).pack(side="left",padx=6)
        self.chart = tk.Canvas(report_page,height=165,background="#10202d",highlightthickness=0)
        self.chart.pack(fill="x",pady=6)
        self.result = self.textbox(report_page)
        log_page = ttk.Frame(pages,padding=8)
        pages.add(log_page,text="Execução")
        self.log = self.textbox(log_page)
        ttk.Label(main,textvariable=self.status).pack(anchor="w",pady=(8,0))
        self.window.protocol("WM_DELETE_WINDOW",self.close)
        self.window.after(150,self.poll)

    @staticmethod
    def textbox(parent):
        scroll = ttk.Scrollbar(parent)
        scroll.pack(side="right",fill="y")
        widget = tk.Text(parent,background="#10202d",foreground="#e6f2f4",insertbackground="white",
                         font=("Consolas",11),yscrollcommand=scroll.set)
        scroll.configure(command=widget.yview)
        widget.pack(fill="both",expand=True)
        return widget

    def pick(self):
        if selected := filedialog.askdirectory():
            self.directory.set(selected)
            existing = Path(selected)/"checkpoint.json"
            if existing.exists():
                saved = json.loads(existing.read_text(encoding="utf-8"))
                self.set_config(saved["config"])
                self.results()

    def set_config(self,config):
        self.config.delete("1.0","end")
        self.config.insert("1.0",json.dumps(config,ensure_ascii=False,indent=2))
        if hasattr(self,"grid"):
            self.render_parameters()

    def render_parameters(self):
        self.grid.delete(*self.grid.get_children())
        query = self.search.get().casefold()
        for p in self.registry.values():
            if query in f"{p.key} {p.group} {p.description}".casefold():
                self.grid.insert("","end",iid=p.key,text=p.key,values=(
                    p.group,p.original,f"{p.minimum:g} – {p.maximum:g}",
                    "Somente simulação" if p.model_only else p.file))

    def set_locks(self,locked):
        try:
            config = defaults() | json.loads(self.config.get("1.0","end"))
        except (ValueError,TypeError) as error:
            messagebox.showerror("Configuração",str(error))
            return
        chosen = set(self.grid.selection())
        config["locked"] = sorted(set(config["locked"])|chosen if locked else set(config["locked"])-chosen)
        config["unlocked"] = sorted(set(config["unlocked"])-chosen if locked else set(config["unlocked"])|chosen)
        self.set_config(config)
        self.status.set(f"{len(chosen)} parâmetro(s) {'bloqueado(s)' if locked else 'liberado(s)'}")

    def load(self):
        if path := filedialog.askopenfilename(filetypes=[("JSON","*.json")]):
            try:
                self.set_config(json.loads(Path(path).read_text(encoding="utf-8-sig")))
            except (ValueError,OSError) as error:
                messagebox.showerror("Configuração",str(error))

    def start(self):
        if self.process:
            return
        try:
            config = defaults() | json.loads(self.config.get("1.0","end"))
            validate(config,self.registry)
            self.active = Path(self.directory.get()).resolve()
            self.active.mkdir(parents=True,exist_ok=True)
            stop = self.active/"stop.request"
            stop.unlink(missing_ok=True)
            path = self.active/"configuration.json"
            write_json(path,config)
            self.process = subprocess.Popen(
                [sys.executable,"-B","-m","tools.balance_optimizer","run",str(path),str(self.active)],
                cwd=ROOT,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,
                encoding="utf-8",errors="replace",
                creationflags=getattr(subprocess,"CREATE_NO_WINDOW",0))
        except (ValueError,OSError,KeyError,TypeError) as error:
            messagebox.showerror("Configuração",str(error))
            return
        self.status.set("Experimento em execução")
        threading.Thread(target=self.read_process,args=(self.process,),daemon=True).start()

    def read_process(self,process):
        for line in process.stdout:
            self.messages.put(line)
        self.messages.put(process.wait())

    def poll(self):
        while not self.messages.empty():
            item = self.messages.get()
            if isinstance(item,int):
                self.process = None
                self.status.set({0:"Experimento concluído",2:"Interrompido. Checkpoint salvo."}.get(item,"Falha. Consulte a execução."))
                self.results()
            else:
                self.log.insert("end",item)
                self.log.see("end")
        self.window.after(150,self.poll)

    def results(self):
        base = Path(self.directory.get())
        path = base/"REPORT.md"
        if not path.exists():
            return
        self.result.delete("1.0","end")
        self.result.insert("1.0",path.read_text(encoding="utf-8"))
        state = json.loads((base/"checkpoint.json").read_text(encoding="utf-8"))
        baseline = state["history"][0]["metrics"]["milestones"]
        best = min(state["history"],key=lambda row:row["metrics"]["score"])["metrics"]["milestones"]
        self.chart.delete("all")
        width = max(500,self.chart.winfo_width())
        maximum = max(max(row["stage"],row["observed"]) for row in best)
        hi = max(row["day"] for row in best)
        self.chart.create_line(42,28,42,142,width-28,142,fill="#7890a0")
        for series,key,color,label in ((best,"stage","#f2bd6c","Meta"),
                                      (baseline,"observed","#a5b9d7","Original"),
                                      (best,"observed","#71dfbb","Melhor")):
            coords = [point for row in series for point in
                      (42+(width-70)*row["day"]/hi,142-100*row[key]/maximum)]
            if len(coords)>2:
                self.chart.create_line(*coords,fill=color,width=2)
            for x,y in zip(coords[::2],coords[1::2]):
                self.chart.create_oval(x-3,y-3,x+3,y+3,fill=color,outline="")
            self.chart.create_text({"Meta":95,"Original":180,"Melhor":265}[label],16,text=label,fill=color)

    def export(self):
        from .exporter import prepare
        if path := filedialog.asksaveasfilename(defaultextension=".patch",filetypes=[("Patch Git","*.patch")]):
            try:
                state = json.loads((Path(self.directory.get())/"checkpoint.json").read_text(encoding="utf-8"))
                digest,_ = prepare(state,path)
                self.log.insert("end",f"Patch exportado. SHA-256 {digest}\n")
                messagebox.showinfo("Exportação",f"Patch exportado.\nSHA-256 {digest}")
            except (ValueError,KeyError,OSError,TypeError) as error:
                messagebox.showerror("Exportação",str(error))

    def stop(self):
        if self.process:
            (self.active/"stop.request").touch()
            self.status.set("Interrupção solicitada")

    def close(self):
        self.stop()
        self.window.destroy()


def launch():
    window = tk.Tk()
    Dashboard(window)
    window.mainloop()
