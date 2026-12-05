require "rails_helper"

RSpec.describe "Users::Invitations" do
  describe "POST /users/invitation" do
    let(:params) { { user: { email: "invitee@example.com" } } }

    before do
      ActionMailer::Base.deliveries.clear
    end

    context "when signed in as a non-admin user" do
      before do
        sign_in(create(:user, admin: false))
        post user_invitation_path, params:
      end

      it "redirects to the root page" do
        expect(response).to redirect_to(root_url)
      end

      it "does not send an invitation email" do
        expect(ActionMailer::Base.deliveries).to be_empty
      end
    end

    context "when not signed in" do
      before do
        post user_invitation_path, params:
      end

      it "redirects to the sign in page" do
        expect(response).to redirect_to(new_user_session_path)
      end

      it "does not send an invitation email" do
        expect(ActionMailer::Base.deliveries).to be_empty
      end
    end
  end
end
