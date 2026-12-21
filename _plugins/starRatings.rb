# Keep star ratings like "★ ★ ★" (e.g. in the /concerts tables) on one line
# by joining consecutive stars with non-breaking spaces.
Jekyll::Hooks.register [:pages, :documents], :post_render do |doc|
  doc.output = doc.output.gsub(/(?<=[★☆]) (?=[★☆])/, "\u00A0")
end
