# Text typed with formatting (incipits, explicits, colophons, notes, italic titles) is stored as HTML.
# RichText.safe keeps that formatting and removes everything else (scripts, event handlers, styles,
# unknown tags), so nothing saved in a record can run in a visitor's browser.
# additional.js has the same list for the grids (safeHtml).
module RichText
	TAGS = %w[div p br b strong i em u s del sup sub span ul ol li blockquote a].freeze
	ATTRIBUTES = %w[href].freeze # links keep their address; http(s), mailto and relative only
	SANITIZER = Rails::Html::SafeListSanitizer.new

	def self.safe(html)
		return "".html_safe if html.blank?
		SANITIZER.sanitize(html.to_s, tags: TAGS, attributes: ATTRIBUTES).html_safe
	end
end
