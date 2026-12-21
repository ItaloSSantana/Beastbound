# Dobo UI — teste da Aventura

Esta experiência usa a demo Fantasy RPG UI de dobo_ui. Os PNGs licenciados ficam apenas na máquina local e não são versionados. A demo permite uso em projetos pessoais e comerciais e restringe a redistribuição dos assets.

Baixe a demo em https://dobo-ui.itch.io/fantasy-rpg-ui-pack e, na raiz do projeto, execute no PowerShell

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\import_dobo_ui.ps1 -ZipPath "D:\Downloads\DEMO - Fantasy RPG UI.zip"
```

Substitua o caminho pelo ZIP real. Abra o projeto no Godot e aguarde a importação dos PNGs antes de executar. A Aventura utiliza os assets locais importados. Sem eles, o projeto mantém a apresentação anterior e registra um aviso no console.
