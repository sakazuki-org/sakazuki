require "rails_helper"

RSpec.describe "User invitation flow" do
  let(:admin) { create(:user, admin: true) }
  let(:invitee_email) { "invitee@example.com" }
  let(:new_password) { "new-password" }

  def send_invitation(email)
    sign_in(admin)
    visit new_user_invitation_path
    fill_in("user_email", with: email)
    click_button("commit")
  end

  def invitation_url
    ActionMailer::Base.deliveries.last.text_part.body.decoded[%r{/users/invitation/accept\?invitation_token=\S+}]
  end

  def accept_invitation(url, password:, password_confirmation: password)
    sign_out(admin)
    visit(url)
    fill_in("user_password", with: password)
    fill_in("user_password_confirmation", with: password_confirmation)
    click_button("commit")
  end

  def sign_in_with(email, password)
    Capybara.reset_sessions!
    visit new_user_session_path
    fill_in("user_email", with: email)
    fill_in("user_password", with: password)
    click_button("commit")
  end

  before do
    ActionMailer::Base.deliveries.clear
  end

  describe "sending an invitation" do
    context "when the email is not registered" do
      before do
        send_invitation(invitee_email)
      end

      it "sends an invitation email to the address" do
        expect(ActionMailer::Base.deliveries.last.to).to contain_exactly(invitee_email)
      end

      it "includes an acceptance link in the email" do
        expect(invitation_url).to be_present
      end
    end

    context "when the email is already registered" do
      let(:registered) { create(:user, admin: false) }

      before do
        send_invitation(registered.email)
      end

      it "does not send an email" do
        expect(ActionMailer::Base.deliveries).to be_empty
      end

      it "shows an error on the email field" do
        expect(page).to have_css("#user_email.is-invalid")
      end
    end
  end

  describe "accepting an invitation" do
    before do
      send_invitation(invitee_email)
    end

    context "with a valid password" do
      before do
        accept_invitation(invitation_url, password: new_password)
      end

      it "allows the invitee to sign in with the password" do
        sign_in_with(invitee_email, new_password)

        expect(page).to have_no_current_path(new_user_session_path)
      end
    end

    context "with a too short password" do
      let(:short_password) { "a" * (Devise.password_length.min - 1) }

      before do
        accept_invitation(invitation_url, password: short_password)
      end

      it "shows an error on the password field" do
        expect(page).to have_css("#invitationsPasswordValidationFeedback")
      end

      it "does not allow the invitee to sign in with the password" do
        sign_in_with(invitee_email, short_password)

        expect(page).to have_current_path(new_user_session_path)
      end
    end

    context "with a mismatched password confirmation" do
      before do
        accept_invitation(invitation_url, password: new_password, password_confirmation: "other-password")
      end

      it "shows an error on the password confirmation field" do
        expect(page).to have_css("#invitationsPasswordConfirmationValidationFeedback")
      end

      it "does not allow the invitee to sign in with the password" do
        sign_in_with(invitee_email, new_password)

        expect(page).to have_current_path(new_user_session_path)
      end
    end

    context "with an invalid token" do
      before do
        sign_out(admin)
        visit accept_user_invitation_path(invitation_token: "invalid")
      end

      it "does not show the password form" do
        expect(page).to have_no_field("user_password")
      end

      it "shows an error message" do
        expect(page).to have_css(".alert-danger")
      end
    end

    context "when the invitation has expired" do
      before do
        url = invitation_url
        sign_out(admin)
        travel(Devise.invite_for + 1.minute)
        visit(url)
      end

      it "does not show the password form" do
        expect(page).to have_no_field("user_password")
      end

      it "shows an error message" do
        expect(page).to have_css(".alert-danger")
      end
    end
  end
end
