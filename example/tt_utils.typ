#let chrmap = eval(
  "(\"1\": 49,\"2\": 50,\"3\": 51,\"4\": 52,\"5\": 53,\"6\": 54,\"7\": 55,\"8\": 56,\"9\": 57,\"0\": 48,\"!\": 33,\"~\": 126,\"`\": 96,\"-\": 45,\"=\": 61,\"_\": 95,\"+\": 43,\"@\": 64,\"#\": 35,\"$\": 36,\"%\": 37,\"^\": 94,\"&\": 38,\"*\": 42,\"(\": 40,\")\": 41,\"q\": 113,\"w\": 119,\"e\": 101,\"r\": 114,\"t\": 116,\"y\": 121,\"u\": 117,\"i\": 105,\"o\": 111,\"p\": 112,\"Q\": 81,\"W\": 87,\"E\": 69,\"R\": 82,\"T\": 84,\"Y\": 89,\"U\": 85,\"I\": 73,\"O\": 79,\"P\": 80,\"a\": 97,\"s\": 115,\"d\": 100,\"f\": 102,\"g\": 103,\"h\": 104,\"j\": 106,\"k\": 107,\"l\": 108,\"A\": 65,\"S\": 83,\"D\": 68,\"F\": 70,\"G\": 71,\"H\": 72,\"J\": 74,\"K\": 75,\"L\": 76,\"z\": 122,\"x\": 120,\"c\": 99,\"v\": 118,\"b\": 98,\"n\": 110,\"m\": 109,\"Z\": 90,\"X\": 88,\"C\": 67,\"V\": 86,\"B\": 66,\"N\": 78,\"M\": 77,\"[\": 91,\"]\": 93,\"\\\\\": 92,\"{\": 123,\"}\": 125,\"|\": 124,\";\": 59,\"'\": 39,\":\": 58,\"\\\"\": 34,\",\": 44,\".\": 46,\"/\": 47,\"<\": 60,\">\": 62,\"?\": 63,\" \": 32,\"\\n\": 10)",
)
#let ESCAPE = "(LATEXESCAPE)"
#let ESCAPE_STRIPSPACES = "(LATEXESCAPESTRIPSPACES)"
#let is_latex = /*%SWAP:true*/ false /*%PAWS*/
#let latexquot(s) = if is_latex {
  ESCAPE
  s.codepoints().map(v => str(chrmap.at(v))).join(",")
  ESCAPE
} else {
  text(raw(s), fill: blue)
}
#let lq(s) = latexquot(s)

#let title(title) = if is_latex {
  latexquot("\\title{")
  ESCAPE_STRIPSPACES
  title
  ESCAPE_STRIPSPACES
  latexquot(" }")
} else [
  #text(size: 2em)[*#title*]
]
#let abstract(body) = if is_latex {
  latexquot("\\begin{abstract}")
  ESCAPE_STRIPSPACES
  body
  ESCAPE_STRIPSPACES
  latexquot("\\end{abstract}\n\\maketitle")
} else [
  = Abstract
  #body
]
#let acknowledgments(body) = if is_latex {
  latexquot("\\begin{acknowledgments}")
  ESCAPE_STRIPSPACES
  body
  ESCAPE_STRIPSPACES
  latexquot("\\end{acknowledgments}")
} else [
  = Acknowledges
  #body
]
#let appendix(title) = if is_latex {
  latexquot("\\appendix\\section{")
  ESCAPE_STRIPSPACES
  title
  ESCAPE_STRIPSPACES
  latexquot(" }")
} else [
  = Appendix: #title
]
#let author(name, email: none, affiliation: ()) = if is_latex {
  latexquot("\\author{" + name + "}")
  if email != none {
    latexquot("\\email{" + email + "}")
  }
  for a in affiliation {
    latexquot("\\affiliation{" + a + "}")
  }
} else {
  linebreak()
  raw(":: " + name + (if email != none { " (" + email + ")" } else { "" }))
}
#let bibliography_texcompat(bib_file) = if is_latex {
  latexquot("\\bibliography{" + bib_file + "}")
  bibliography(bib_file + ".bib")
} else {
  bibliography(bib_file + ".bib")
}
#let fig(
  image_name,
  caption: [],
  label: none,
  fullwidth: false,
  width: 1,
) = if is_latex {
  latexquot("\\begin{figure" + (if fullwidth { "*" } else {}) + "}")
  latexquot("\\includegraphics[width=" + str(width) + "\\linewidth]{" + image_name + "}")
  latexquot("\\caption{")
  ESCAPE_STRIPSPACES
  caption
  ESCAPE_STRIPSPACES
  latexquot("} ")
  if label != none {
    latexquot("\label{" + repr(label).slice(1, -1) + "}\n")
  }
  latexquot("\\end{figure" + (if fullwidth { "*" } else {}) + "}")
} else [
  #figure(
    image(image_name),
    caption: caption,
  ) #label
]

#let tab(heading, contents, l) = if not is_latex {
  [#figure([
      #let n = heading.len()
      #table(
        columns: n,
        stroke: none,
        ..heading,
        table.hline(),
        ..contents.map(v => (..v.slice(0, n), ..([],) * (n - v.len()))).flatten()
      )
    ]) #l]
} else {
  latexquot("\\begin{table}[h]\n")
  latexquot("\\caption{")
  latexquot("\\label{" + repr(l).slice(1, -1) + "}")
  latexquot("}\n")
  latexquot("\\begin{ruledtabular}\n")
  latexquot("\\begin{tabular}{ccc}\n")
  for (i, s) in heading.enumerate() {
    if i != 0 {
      latexquot(" &")
    }
    // ESCAPE_STRIPSPACES
    s
    // ESCAPE_STRIPSPACES
  }
  latexquot("\\\\\n\\hline\n")
  for v in contents {
    for (i, s) in v.enumerate() {
      if i != 0 {
        latexquot(" &")
      }
      // ESCAPE_STRIPSPACES
      s
      // ESCAPE_STRIPSPACES
    }
    latexquot("\\\\\n")
  }
  latexquot("\\end{tabular}\n")
  latexquot("\\end{ruledtabular}\n")
  latexquot("\\end{table}\n")
}
