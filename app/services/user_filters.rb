class UserFilters
  FILTER_LIST = [
    :activity,
    :office
  ].freeze
  ACTIVITIES = ['active', 'inactive'].freeze

  def initialize(users, filters)
    @users = users
    @filters = filters
  end

  def apply
    FILTER_LIST.each do |filter|
      send(filter, @filters[filter]) if @filters[filter].to_s.present?
    end
    @users
  end

  private

  def office(value)
    @users = @users.where(office_id: value)
  end

  def activity(value)
    return unless ACTIVITIES.include?(value)
    @users = @users.public_send(value)
  end

end
