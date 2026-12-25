class UserGridStatesController < ApplicationController
	skip_before_action :authenticate_user!, only: %i[ get ]
	skip_around_action :mark_data_changed # changes nothing the grids show
	# Shared views (the View options list) are managed by admins; anyone signed in can save their own grid.
	before_action :allow_for_admin, only: %i[ sort set_default ]

	def save
		return head(:forbidden) if params[:state_name].present? && !current_user.admin?

		ugs = UserGridState.find_or_create_by(
			user: params[:state_name].present? ? nil : current_user,
			record_type: params[:record_type],
			state_name: params[:state_name],
		)
		ugs.state = JSON.parse(params[:state])
		ugs.filters = JSON.parse(params[:filters])
		ugs.save!
	end

	def destroy
		ugs = UserGridState.find(params[:id])
		return head(:forbidden) unless current_user.admin? || ugs.user_id == current_user.id

		ugs.destroy
		redirect_to sections_path
	end

	def get
		# By id: a shared view or one of your own (other people's saved views stay private).
		ugs_params = params[:id].present? ? {id: params[:id], user_id: [nil, current_user&.id].uniq} : {record_type: params[:record_type], user: current_user}
		ugs = UserGridState.where(ugs_params).first
		return head(:not_found) unless ugs

		render json: {state: ugs.state, filters: ugs.filters, title: ugs.state_name }
	end

	def sort
		params[:ids].each_with_index do |id, i|
	      UserGridState.where(id: id).update_all(index: i + 1)
	    end
	    render json: {success: true}
	end

	def set_default
		UserGridState.where(record_type: params[:record_type]).all.update_all(is_default: false)
		UserGridState.find(params[:user_grid_state_id]).update(is_default: true)
		render json: {success: true}
	end

end
