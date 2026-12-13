# The name shown on a manuscript link's button ("e-codices", "Manuscriptorium", ...) instead of
# the full web address. Existing links get the name of their site.
class AddLabelToManuscriptUrls < ActiveRecord::Migration[7.0]
  class Link < ActiveRecord::Base
    self.table_name = "manuscript_urls"
  end

  def up
    add_column :manuscript_urls, :label, :string, default: "", null: false
    Link.reset_column_information
    Link.find_each { |link| link.update_columns(label: ManuscriptUrl.site_name(link.url)) }
  end

  def down
    remove_column :manuscript_urls, :label
  end
end
