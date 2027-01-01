function Meta(meta)
  if not FORMAT:match("latex") then
    return nil
  end

  local preamble_path = quarto.utils.resolve_path("../resources/pdf-preamble.tex")
  local file = io.open(preamble_path, "r")
  if not file then
    error("PDF プリアンブルを読み込めません: " .. preamble_path)
  end

  local preamble = file:read("*a")
  file:close()

  meta["header-includes"] = meta["header-includes"] or pandoc.MetaList({})
  meta["header-includes"]:insert(
    pandoc.MetaBlocks({pandoc.RawBlock("latex", preamble)})
  )
  return meta
end
