"""Locate numeric leaves in GDScript literal catalogues without executing them."""
import ast
import re
from functools import lru_cache


@lru_cache(maxsize=24)
def numeric_leaves(source, name):
    start = re.search(rf"^const {name} := ", source, re.M).end()
    line_end = source.index("\n", start)
    if source[start] not in "[{":
        stop = line_end
    elif source[start:line_end].rstrip().endswith(("]", "}")):
        stop = line_end
    else:
        stop = line_end + re.search(r"^[]}]\s*$", source[line_end:], re.M).end()
    # Replace the StringName prefix while preserving byte columns.
    block = source[start:stop]
    normalized = re.sub(r'&(?=")', " ", block)
    tree = ast.parse(normalized, mode="eval").body
    lines = normalized.splitlines(keepends=True)
    offsets = [start]
    for line in lines:
        offsets.append(offsets[-1] + len(line))
    result = {}

    def point(line, byte_column):
        return offsets[line-1] + len(lines[line-1].encode("utf-8")[:byte_column].decode("utf-8"))

    def walk(node, path):
        if isinstance(node, ast.Dict):
            for key, value in zip(node.keys, node.values):
                walk(value, (*path, ast.literal_eval(key)))
        elif isinstance(node, (ast.List, ast.Tuple)):
            for index, value in enumerate(node.elts):
                walk(value, (*path, index))
        elif isinstance(node, ast.Constant) and type(node.value) in (int, float):
            result[path] = (node.value, point(node.lineno,node.col_offset),
                            point(node.end_lineno,node.end_col_offset))
    walk(tree, ())
    return result
