local callout_classes = {
  callout = true,
  ["callout-note"] = true,
  ["callout-tip"] = true,
  ["callout-warning"] = true,
  ["callout-caution"] = true,
  ["callout-important"] = true,
}

function Pandoc(doc)
  if doc.meta["show-instructor-callouts"] == true then
    return nil
  end

  return doc:walk({
    Div = function(div)
      if not div.classes:includes("inst") then
        return nil
      end

      for _, class in ipairs(div.classes) do
        if callout_classes[class] then
          return {}
        end
      end
    end
  })
end
