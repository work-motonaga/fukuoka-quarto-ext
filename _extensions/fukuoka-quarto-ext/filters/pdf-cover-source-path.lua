local function escape_latex(text)
  return text
    :gsub("\\", "\\textbackslash{}")
    :gsub("([#$%%&{}_])", "\\%1")
    :gsub("~", "\\textasciitilde{}")
    :gsub("%^", "\\textasciicircum{}")
end

function Meta(meta)
  if not FORMAT:match("latex") or meta["cover-source-path"] ~= true then
    return nil
  end

  if not quarto.project.directory then
    error("cover-source-path を使用するには Quarto プロジェクト内の QMD が必要です")
  end

  if not quarto.doc.input_file or quarto.doc.input_file == "" then
    error("入力 QMD のパスを取得できません")
  end

  local relative_path = pandoc.path.make_relative(
    quarto.doc.input_file,
    quarto.project.directory
  )
  relative_path = pandoc.path.normalize(relative_path):gsub("\\", "/")

  if relative_path == ".." or relative_path:match("^%.%./") then
    error("入力 QMD が Quarto プロジェクトの外部にあります")
  end

  local display_path = relative_path:gsub("/", " / ")
  local audience_label
  if meta["show-instructor-callouts"] == true then
    audience_label = " (指導員向け)"
  else
    audience_label = " (受講者向け)"
  end

  local header = [[
\usepackage{eso-pic}
\AtBeginDocument{%
  \AddToShipoutPictureFG*{%
    \AtPageUpperLeft{%
      \put(\LenToUnit{20mm},\LenToUnit{-10mm}){%
        \footnotesize\color{headerAccent}\texttt{]] ..
    escape_latex(display_path) .. [[}]] ..
    escape_latex(audience_label) .. [[}%
    }%
  }%
}
]]

  meta["header-includes"] = meta["header-includes"] or pandoc.MetaList({})
  meta["header-includes"]:insert(
    pandoc.MetaBlocks({pandoc.RawBlock("latex", header)})
  )
  return meta
end
