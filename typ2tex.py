import sys
import os
from os.path import join, basename, dirname, abspath
import subprocess
import tempfile
import shutil
import re

DBG_KEEP_WORKING_DIR = False

TEX_FILE_NAME = "./template.tex"
PDF_FILE_NAME = "./out.pdf"

src_dir = dirname(TEX_FILE_NAME)


if len(sys.argv) == 2 and sys.argv[1] == "init":
    t2t_dir = join(dirname(abspath(__file__)), "example")
    if len(os.listdir(src_dir)) > 0:
        print("!! error: cannot init because current directory is not empty")
        sys.exit(1)
    print("initializing the example project in this directory")
    for file in os.listdir(t2t_dir):
        shutil.copy(join(t2t_dir, file), join(src_dir, file))
    sys.exit(0)

if len(sys.argv) != 1:
    print("!! error: expected either no arguments or `init`")
    sys.exit(1)

if not os.access(TEX_FILE_NAME, os.R_OK):
    print(f"!! error: template tex file ({TEX_FILE_NAME}) does not exist")
    sys.exit(1)


def gen_latexquot(text: str):
    # return (
    #     '#latexquot("'
    #     + text.replace("\\", "\\\\")
    #     .replace("\n", "\\n")
    #     .replace("\r", "\\r")
    #     .replace("\t", "\\t")
    #     .replace('"', '\\"')
    #     + '")'
    # )
    return "(LATEXESCAPE)" + (",".join([str(ord(x)) for x in text])) + "(LATEXESCAPE)"


def typst_preproc(src: str) -> str:

    src = re.sub(r"@fig:([a-zA-Z0-9_]+)", r'#latexquot("Fig.~\\\\ref{fig:\1}")', src)
    src = re.sub(r"@tab:([a-zA-Z0-9_]+)", r'#latexquot("Table~\\\\ref{tab:\1}")', src)
    src = re.sub(r"\/\/\%INJECT:\s*(.*)\s*\n", r"\1\n", src)
    src = re.sub(r"\/\*\%INJECT:([\s\S]*?)\*\/", r"\1", src)
    src = re.sub(r"\/\*\%SWAP:([\s\S]*?)\*\/([\s\S]*?)\/\*\%PAWS\*\/", r"\1", src)
    src = re.sub(r"\/\*\%:([\s\S]*?)\*\/", lambda x: gen_latexquot(x[1]), src)
    src = re.sub(
        r"@([a-zA-Z0-9_]+)(?![a-zA-Z0-9_]*\.edu)", r'#latexquot("\\\\cite{\1}")', src
    )

    return src


def latex_postproc(src: str) -> str:
    src = "".join(
        [
            "".join([chr(int(y)) for y in x.split(",")]) if i % 2 == 1 else x
            for i, x in enumerate(src.split("(LATEXESCAPE)"))
        ]
    )
    src = re.sub(r"\s*\(LATEXESCAPESTRIPSPACES\)\s*", "", src)
    return src


def convert_typst_chunk(typ_path: str, tex_path: str | None):
    with open(typ_path, "r", encoding="utf8") as f:
        typ_src = f.read()
    typ_src = typst_preproc(typ_src)
    with open(typ_path, "w", encoding="utf8") as f:
        f.write(typ_src)

    if tex_path is None:
        return

    subprocess.run(["pandoc", typ_path, "-o", tex_path], cwd=tmp_work)
    with open(tex_path, "r", encoding="utf8") as f:
        tex_src = f.read()
    tex_src = latex_postproc(tex_src)
    if DBG_KEEP_WORKING_DIR:
        with open(tex_path + "_patched.tex", "w", encoding="utf8") as f:
            f.write(tex_src)
    return tex_src


with tempfile.TemporaryDirectory(
    prefix="test_", delete=not DBG_KEEP_WORKING_DIR
) as tmp:
    tmp_work = join(tmp, "work")
    shutil.copytree(src_dir, tmp_work, dirs_exist_ok=True)

    with open(TEX_FILE_NAME, "r", encoding="utf8") as f_tex_patched:
        tex_src = f_tex_patched.readlines()

    tex_patched = []
    TYPST_INJECT_SENTINEL = "%\\INJECT "
    TYPST_PREPROC_SENTINEL = "%\\PREPROC "
    i = 0
    for line in tex_src:
        if line.startswith(TYPST_INJECT_SENTINEL):
            typ_src = join(tmp_work, line[len(TYPST_INJECT_SENTINEL) :].strip())
            typtex_dst = join(tmp, f"{i}.tex")
            i += 1
            patch = convert_typst_chunk(typ_src, typtex_dst)
            tex_patched.append(patch + "\n")
        elif line.startswith(TYPST_PREPROC_SENTINEL):
            typ_src = join(tmp_work, line[len(TYPST_PREPROC_SENTINEL) :].strip())
            convert_typst_chunk(typ_src, None)
        else:
            tex_patched.append(line)

    tex_patched_file = join(tmp_work, basename(TEX_FILE_NAME))
    with open(tex_patched_file, "w", encoding="utf8") as f_tex_patched:
        f_tex_patched.write("".join(tex_patched))

    subprocess.run(["latexmk", "-pdf", "-silent", tex_patched_file], cwd=tmp_work)

    shutil.copy(tex_patched_file.removesuffix(".tex") + ".pdf", PDF_FILE_NAME)
