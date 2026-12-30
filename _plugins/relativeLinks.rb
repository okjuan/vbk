require 'uri'

# Relative URLs in a post (e.g. `<source src="assets/clip.m4a">`) only resolve correctly when the
# browser is at the post's own URL, but the same HTML is also shown elsewhere:
#   - in hovercards on other posts (see hoverCards.rb),
#   - on revision pages at `<permalink>/revs/N/` (see revisions.rb),
#   - at `<permalink>/` in local dev, because `jekyll serve` redirects `/foo` to `/foo/` when a
#     `foo/` directory (e.g. `foo/revs/`) also exists.
# So rewrite them into root-relative URLs, resolved against the URL of the post they came from.
module RelativeLinks
  ORIGIN = 'http://localhost'
  HTML_TAG = /<[a-zA-Z][^>]*>/
  URL_ATTRIBUTE = /(\s(?:href|src|poster)\s*=\s*)(["'])(.*?)\2/m
  # scheme (https:, mailto:, data:, ...), root- or protocol-relative, fragment-only or query-only
  NOT_RELATIVE = %r{\A(?:[a-zA-Z][a-zA-Z\d+.-]*:|/|#|\?)}

  def self.resolve(html, base_path)
    base = URI.join(ORIGIN, base_path)
    html.gsub(HTML_TAG) do |tag|
      tag.gsub(URL_ATTRIBUTE) { "#{$1}#{$2}#{resolve_url(base, $3)}#{$2}" }
    end
  rescue URI::Error
    html
  end

  def self.resolve_url(base, url)
    return url if url.strip.empty? || url.match?(NOT_RELATIVE)
    URI.join(base, url).to_s.delete_prefix(ORIGIN)
  rescue URI::Error
    url
  end
end

Jekyll::Hooks.register :posts, :post_render do |post|
  post.output = RelativeLinks.resolve(post.output, "#{post.site.baseurl}#{post.url}")
end

Jekyll::Hooks.register :pages, :post_render do |page|
  if page.is_a?(Revision::RevisionPage)
    post = page.data['current_post']
    page.output = RelativeLinks.resolve(page.output, "#{page.site.baseurl}#{post.url}")
  end
end
