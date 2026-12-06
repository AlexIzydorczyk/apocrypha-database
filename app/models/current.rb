# Values cached for the duration of one request (Rails resets them between requests).
class Current < ActiveSupport::CurrentAttributes
  attribute :latin_writing_system_id
end
