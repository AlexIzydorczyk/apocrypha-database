class ApplicationRecord < ActiveRecord::Base
  primary_abstract_class

  # ORDER BY these text columns alphabetically, accented letters with their base letter (č with c).
  # The database's own order is by character code, which puts every accented letter after z.
  # "und-x-icu" is PostgreSQL's built-in international (ICU) order.
  def self.alphabetical_order(*columns)
    order(*columns.map { |column| Arel.sql(%(#{column} COLLATE "und-x-icu")) })
  end
end
