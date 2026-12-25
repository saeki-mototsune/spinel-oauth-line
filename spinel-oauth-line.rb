# spinel-oauth-line: sign-in with LINE (LINE Login v2.1), a provider for
# spinel-oauth.
require "spinel-oauth"

module SpinelOauth
  # https://developers.line.biz/en/docs/line-login/integrate-line-login/
  # The client id is the channel ID and the client secret the channel
  # secret. The address is in the ID token alone, so the profile is LINE's
  # own reading of that token: its verify endpoint checks the signature,
  # the channel and the expiry, and answers the token's claims.
  class LineProvider < Provider
    # asks_email adds the email scope, which LINE lets a channel name only
    # once its email address permission has been granted.
    def initialize(client_id, client_secret, asks_email = false)
      super(client_id, client_secret)
      @asks_email = asks_email
    end

    # @return [String]
    def provider_name = "line"

    # @return [String]
    def provider_label = "LINE"

    # @return [String]
    def authorize_endpoint = "https://access.line.me/oauth2/v2.1/authorize"

    # @return [String]
    def token_endpoint = "https://api.line.me/oauth2/v2.1/token"

    # @return [String]
    def profile_endpoint = "https://api.line.me/oauth2/v2.1/verify"

    # openid gives the ID token, profile its name and picture.
    # @return [String]
    def scope_text = @asks_email ? "profile openid email" : "profile openid"

    # LINE takes the channel's id and secret in the form.
    # @return [HttpRequest]
    def token_request(code, redirect_uri, verifier)
      # Bound first: spinel-oauth's NOTES.md rule 58.
      body = Secure.form_text([["grant_type", "authorization_code"], ["code", code], ["redirect_uri", redirect_uri],
                               ["client_id", client_id], ["client_secret", client_secret], ["code_verifier", verifier]])
      HttpRequest.new("POST", token_endpoint, body, { "Accept" => "application/json" })
    end

    # @return [HttpRequest]
    def profile_request(token)
      id_token = token.field_text("id_token")
      raise Error.new(Error::PROVIDER, "the token answer has no id_token") if id_token.empty?

      body = Secure.form_text([["id_token", id_token], ["client_id", client_id]])
      HttpRequest.new("POST", profile_endpoint, body, { "Accept" => "application/json" })
    end

    # email is missing unless it was asked for and the person has one. LINE does
    # not document whether it is confirmed: it is given as not verified.
    # @return [Profile]
    def read_profile(document)
      uid = document.field_text("sub")
      full_name = document.field_text("name")
      email = document.field_text("email")
      image = document.field_text("picture")
      Profile.new(uid, full_name, email, false, image)
    end
  end
end
