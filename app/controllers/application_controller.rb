class ApplicationController < ActionController::Base
	before_action :authenticate_user!
	skip_before_action :authenticate_user!, only: %i[ how_to_use about contact research ]
	helper_method :grouped_people, :return_path
	# Any request that can change data makes the cached grids rebuild (see GridCache). Signing in doesn't.
	around_action :mark_data_changed, unless: -> { request.get? || request.head? || devise_controller? }

	def index
	end

	# Each controller names the read-only pages anyone may open (`except: %i[ index show ]`);
	# every other action, including ones added later, is for editors only.
	def allow_for_editor
		unless current_user.present? and current_user.adm_editor?
			flash[:alert] = 'access not authorized'
			redirect_back(fallback_location: root_path)
		end
	end

	def allow_for_admin
		unless current_user.present? and current_user.admin?
			flash[:alert] = 'access not authorized'
			redirect_back(fallback_location: root_path)
		end
	end

	private

	def mark_data_changed
		yield
	ensure
		GridCache.data_changed!
	end

	# Where an edit page goes back to after saving or cancelling: the grid the editor came from
	# (?old_path=/people). Only paths on this site are accepted.
	def return_path
		path = params[:old_path].to_s
		path if path.start_with?("/") && !path.start_with?("//")
	end

	# Contents can be added to a manuscript or a booklet; their forms send the parent's class name.
	CONTENT_PARENT_TYPES = %w[Manuscript Booklet].freeze

	def content_parent(type, id)
		raise ActionController::BadRequest, "unsupported parent type" unless CONTENT_PARENT_TYPES.include?(type)
		type.constantize.find(id)
	end


	# People grouped by the roles they appear in, for the person pickers in edit forms.
	# Built on first use: it loads every person several times over, and used to run
	# before every request from a signed-in user, even on pages that never show it.
	def grouped_people
		@grouped_people ||= build_grouped_people
	end

	def build_grouped_people
		scribes = Person.joins(:person_references).where(person_references: { reference_type: 'scribe' })
		authors = (Person.joins(:person_references).where(person_references: { reference_type: 'author' }) + Person.joins(:contents) + Person.joins("INNER JOIN booklists ON booklists.scribe_id = people.id").all).uniq
		editors = Person.joins(:person_references).where(person_references: { reference_type: 'editor' })
		translators = Person.joins(:person_references).where(person_references: { reference_type: 'translator' })
		correspondents = Person.joins(:person_references).where(person_references: { reference_type: 'correspondent' })
		transcribers = Person.joins(:person_references).where(person_references: { reference_type: 'transcriber' })
		compilers = Person.joins(:person_references).where(person_references: { reference_type: 'compiler' })
		owners = (Person.joins(:ownerships).all + Person.joins("INNER JOIN booklists ON booklists.library_owner_id = people.id").all).uniq
		no_role = Person.where.not(id: scribes.map(&:id) + authors.map(&:id) + editors.map(&:id) + translators.map(&:id) + correspondents.map(&:id) + transcribers.map(&:id) + compilers.map(&:id) + owners.map(&:id))
		{
			scribe: scribes.uniq,
			author: authors.uniq,
			editor: editors.uniq,
			translator: translators.uniq,
			correspondent: correspondents.uniq,
			transcriber: transcribers.uniq,
			compiler: compilers.uniq,
			owner: owners.uniq,
			no_role: no_role.uniq,
		}
	end

end
