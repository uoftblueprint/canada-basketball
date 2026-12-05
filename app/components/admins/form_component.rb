module Admins
  class FormComponent < ViewComponent::Base
    def initialize(admin:)
      super()
      @admin = admin
    end

    private

    attr_reader :admin

    def role_options = Admin.roles.keys.map { |role| [Admin.role_name(role), role] }
  end
end
