require "test_helper"

class AdminsControllerTest < ActionDispatch::IntegrationTest
  test "index is accessible by admins" do
    create_logged_in_admin

    get admins_path

    assert_response :success
  end

  test "index lists admin names and emails" do
    create_logged_in_admin
    create(:admin, name: "Jane Doe", email: "jane@test.com")

    get admins_path

    assert_select "#admins_index_table .grid > div", text: "Jane Doe"
    assert_select "#admins_index_table .grid > div", text: "jane@test.com"
  end

  test "index redirects camp users" do
    create_logged_in_camp

    get admins_path

    assert_redirected_to login_path
    assert_equal I18n.t("authentication.require_manager"), flash[:error]
  end

  test "index redirects logged out users" do
    get admins_path

    assert_redirected_to login_path
    assert_equal I18n.t("authentication.require_login"), flash[:error]
  end

  test "index csv lists admin emails" do
    create_logged_in_admin
    create(:admin, email: "jane@test.com")

    get admins_path(format: :csv)

    assert_includes response.body, "jane@test.com"
  end

  test "index csv leaves out password digests" do
    admin = create_logged_in_admin

    get admins_path(format: :csv)

    assert_not_includes response.body, admin.password_digest
  end

  test "index csv redirects camp users" do
    create_logged_in_camp

    get admins_path(format: :csv)

    assert_redirected_to login_path
  end

  test "new is accessible by admins" do
    create_logged_in_admin

    get new_admin_path

    assert_response :success
  end

  test "create makes a new admin" do
    create_logged_in_admin

    assert_difference("Admin.count", 1) do
      post admins_path, params: {
        admin: { name: "Jane Doe", email: "jane@test.com", password: "password", password_confirmation: "password" }
      }
    end

    assert_redirected_to admins_path
    assert_equal I18n.t("admins.create.success"), flash[:success]
    assert Admin.exists?(email: "jane@test.com")
  end

  test "create re-renders new with invalid params" do
    create_logged_in_admin

    assert_no_difference("Admin.count") do
      post admins_path, params: {
        admin: { name: "", email: "", password: "password", password_confirmation: "password" }
      }
    end

    assert_response :unprocessable_content
  end

  test "admin can access the edit admin page" do
    create_logged_in_admin
    admin = create(:admin)

    get edit_admin_path(admin)

    assert_response :success
  end

  test "edit admin page is prefilled with the admin's email and name" do
    create_logged_in_admin
    admin = create(:admin, name: "Jane Doe", email: "jane@test.com")

    get edit_admin_path(admin)

    assert_select "input[name='admin[email]'][value=?]", "jane@test.com"
    assert_select "input[name='admin[name]'][value=?]", "Jane Doe"
    assert_select "input[name='admin[password]']"
    assert_select "input[name='admin[password_confirmation]']"
  end

  test "edit returns not found for a nonexistent admin" do
    create_logged_in_admin

    get edit_admin_path(0)

    assert_response :not_found
  end

  test "admin can update an admin's email, name, and password" do
    create_logged_in_admin
    admin = create(:admin)

    patch admin_path(admin), params: {
      admin: { email: "new@test.com", name: "New Name", password: "newpassword", password_confirmation: "newpassword" }
    }

    assert_redirected_to admins_path
    assert_equal I18n.t("admins.update.success"), flash[:success]
    admin.reload
    assert_equal "new@test.com", admin.email
    assert_equal "New Name", admin.name
    assert admin.authenticate("newpassword")
  end

  test "leaving password blank keeps the current password" do
    create_logged_in_admin
    admin = create(:admin, password: "password")

    patch admin_path(admin), params: {
      admin: { email: admin.email, name: "Renamed", password: "", password_confirmation: "" }
    }

    assert_redirected_to admins_path
    admin.reload
    assert_equal "Renamed", admin.name
    assert admin.authenticate("password")
  end

  test "update fails when password confirmation does not match" do
    create_logged_in_admin
    admin = create(:admin, password: "password")

    patch admin_path(admin), params: {
      admin: { email: admin.email, name: admin.name, password: "newpassword", password_confirmation: "different" }
    }

    assert_response :unprocessable_content
    assert admin.reload.authenticate("password")
  end

  test "update fails with an invalid email" do
    create_logged_in_admin
    admin = create(:admin, email: "old@test.com")

    patch admin_path(admin), params: { admin: { email: "not-an-email", name: admin.name } }

    assert_response :unprocessable_content
    assert_equal "old@test.com", admin.reload.email
  end

  test "update fails with a blank name" do
    create_logged_in_admin
    admin = create(:admin, name: "Old Name")

    patch admin_path(admin), params: { admin: { email: admin.email, name: "" } }

    assert_response :unprocessable_content
    assert_equal "Old Name", admin.reload.name
  end

  test "update fails with an email already taken by another admin" do
    create_logged_in_admin
    create(:admin, email: "taken@test.com")
    admin = create(:admin, email: "mine@test.com")

    patch admin_path(admin), params: { admin: { email: "TAKEN@test.com", name: admin.name } }

    assert_response :unprocessable_content
    assert_equal "mine@test.com", admin.reload.email
  end

  [
    { who: "A camp", logged_in_as_camp: true, message: I18n.t("authentication.require_manager") },
    { who: "A logged out user", logged_in_as_camp: false, message: I18n.t("authentication.require_login") }
  ].each do |user|
    test "#{user[:who]} cannot access the new admin page" do
      create_logged_in_camp if user[:logged_in_as_camp]

      get new_admin_path

      assert_redirected_to login_path
      assert_equal user[:message], flash[:error]
    end

    test "#{user[:who]} cannot access the edit admin page" do
      create_logged_in_camp if user[:logged_in_as_camp]
      admin = create(:admin)

      get edit_admin_path(admin)

      assert_redirected_to login_path
      assert_equal user[:message], flash[:error]
    end

    test "#{user[:who]} cannot create an admin" do
      create_logged_in_camp if user[:logged_in_as_camp]

      assert_no_difference("Admin.count") do
        post admins_path, params: {
          admin: { name: "Sneaky", email: "sneaky@test.com", password: "password", password_confirmation: "password" }
        }
      end

      assert_redirected_to login_path
      assert_equal user[:message], flash[:error]
    end

    test "#{user[:who]} cannot update an admin" do
      create_logged_in_camp if user[:logged_in_as_camp]
      admin = create(:admin, name: "Old Name")

      patch admin_path(admin), params: { admin: { name: "Hacked" } }

      assert_redirected_to login_path
      assert_equal "Old Name", admin.reload.name
      assert_equal user[:message], flash[:error]
    end
  end

  test "destroy deletes the admin" do
    create_logged_in_admin
    admin = create(:admin)

    assert_difference("Admin.count", -1) { delete admin_path(admin) }

    assert_redirected_to admins_path
    assert_equal I18n.t("admins.destroy.success"), flash[:success]
  end

  test "destroy redirects camp users" do
    create_logged_in_camp
    admin = create(:admin)

    assert_no_difference("Admin.count") { delete admin_path(admin) }

    assert_redirected_to login_path
  end

  test "destroy redirects logged out users" do
    admin = create(:admin)

    assert_no_difference("Admin.count") { delete admin_path(admin) }

    assert_redirected_to login_path
  end

  test "destroy does not delete the last remaining admin" do
    admin = create_logged_in_admin

    assert_no_difference("Admin.count") { delete admin_path(admin) }

    assert_redirected_to admins_path
    assert_equal I18n.t("admins.destroy.last_admin"), flash[:error]
  end

  test "admin who deletes their own account is logged out on the next request" do
    admin = create_logged_in_admin
    create(:admin)

    assert_difference("Admin.count", -1) { delete admin_path(admin) }

    get admins_path

    assert_redirected_to login_path
  end

  test "admin deleted mid-session is denied access on the next request" do
    admin = create_logged_in_admin
    admin.destroy

    get admins_path

    assert_redirected_to login_path
    assert_equal I18n.t("authentication.require_login"), flash[:error]
  end

  test "stale session identity is cleared after the admin record is deleted" do
    admin = create_logged_in_admin
    admin.destroy

    get admins_path

    assert_nil session[:identity]
  end

  test "new renders the modal as a turbo stream" do
    create_logged_in_admin

    get new_admin_path, headers: { "Accept" => "text/vnd.turbo-stream.html" }

    assert_response :success
    assert_turbo_stream action: :replace, target: "modal"
  end

  test "create re-renders the modal with invalid params" do
    create_logged_in_admin

    assert_no_difference("Admin.count") do
      post admins_path,
           params: { admin: { name: "", email: "bad" } },
           headers: { "Accept" => "text/vnd.turbo-stream.html" }
    end

    assert_response :unprocessable_content
    assert_turbo_stream status: :unprocessable_content, action: :replace, target: "modal"
  end

  test "edit renders the modal as a turbo stream" do
    create_logged_in_admin
    admin = create(:admin)

    get edit_admin_path(admin), headers: { "Accept" => "text/vnd.turbo-stream.html" }

    assert_response :success
    assert_turbo_stream action: :replace, target: "modal"
  end

  test "update re-renders the modal with invalid params" do
    create_logged_in_admin
    admin = create(:admin)

    patch admin_path(admin),
          params: { admin: { name: "", email: "bad" } },
          headers: { "Accept" => "text/vnd.turbo-stream.html" }

    assert_response :unprocessable_content
    assert_turbo_stream status: :unprocessable_content, action: :replace, target: "modal"
  end

  test "edit shows the password hint but new does not" do
    create_logged_in_admin
    admin = create(:admin)

    get edit_admin_path(admin)
    assert_select "#admin_password_hint", text: I18n.t("admins.form_component.password_hint")

    get new_admin_path
    assert_select "#admin_password_hint", count: 0
  end

  test "analysts cannot view the admins index" do
    create_logged_in_admin(role: :analyst)

    get admins_path

    assert_redirected_to login_path
    assert_equal I18n.t("authentication.require_manager"), flash[:error]
  end

  test "analysts cannot access the new admin page" do
    create_logged_in_admin(role: :analyst)

    get new_admin_path

    assert_redirected_to login_path
    assert_equal I18n.t("authentication.require_manager"), flash[:error]
  end

  test "analysts cannot access the edit admin page" do
    create_logged_in_admin(role: :analyst)
    admin = create(:admin)

    get edit_admin_path(admin)

    assert_redirected_to login_path
    assert_equal I18n.t("authentication.require_manager"), flash[:error]
  end

  test "analysts cannot create an admin" do
    create_logged_in_admin(role: :analyst)

    assert_no_difference("Admin.count") do
      post admins_path, params: {
        admin: { name: "Unauthorized Admin", email: "test@test.com", password: "password",
                 password_confirmation: "password" }
      }
    end

    assert_redirected_to login_path
    assert_equal I18n.t("authentication.require_manager"), flash[:error]
  end

  test "analysts cannot update an admin" do
    create_logged_in_admin(role: :analyst)
    admin = create(:admin, name: "Old Name")

    patch admin_path(admin), params: { admin: { name: "New Name" } }

    assert_redirected_to login_path
    assert_equal "Old Name", admin.reload.name
    assert_equal I18n.t("authentication.require_manager"), flash[:error]
  end

  test "analysts cannot delete an admin" do
    create_logged_in_admin(role: :analyst)
    admin = create(:admin)

    assert_no_difference("Admin.count") { delete admin_path(admin) }

    assert_redirected_to login_path
    assert_equal I18n.t("authentication.require_manager"), flash[:error]
  end
end
