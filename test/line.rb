# LINE's requests and its profile, as developers.line.biz gives them.
require "spinel-oauth-line"
require "spinel-oauth/testing"
require_relative "support/check"

NOW = 1_800_000_000
BACK = "https://app.example/auth/line/callback"

def finish_with(transport)
  client = SpinelOauth::Client.new(SpinelOauth::LineProvider.new("1234567890", "sec"), transport)
  attempt = SpinelOauth::Attempt.new("line", "st", "ver", "", NOW)
  client.finish(attempt, "", BACK, SpinelOauth::CallbackQuery.new("c", "st", ""), NOW)
end

def sign_in(transport, body)
  transport.queue_answer(200, "{\"access_token\":\"tok\",\"expires_in\":2592000,\"id_token\":\"h.p.s\"," \
                              "\"refresh_token\":\"r\",\"scope\":\"profile openid\",\"token_type\":\"Bearer\"}")
  transport.queue_answer(200, body)
  finish_with(transport)
end

def refusal(transport)
  finish_with(transport)
  ""
rescue SpinelOauth::Error => e
  e.message
end

SpinelOauthTest.test "the authorize URL" do
  client = SpinelOauth::Client.new(SpinelOauth::LineProvider.new("1234567890", "sec"), SpinelOauth::FakeTransport.new)
  attempt = SpinelOauth::Attempt.new("line", "st", "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk", "", NOW)
  assert_equal(
    "https://access.line.me/oauth2/v2.1/authorize?response_type=code&client_id=1234567890" \
    "&redirect_uri=https%3A%2F%2Fapp.example%2Fauth%2Fline%2Fcallback&scope=profile%20openid" \
    "&state=st&code_challenge=E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM&code_challenge_method=S256",
    client.authorize_url_for(attempt, BACK)
  )
  assert_equal("LINE", SpinelOauth::LineProvider.new("", "").provider_label)
  assert_equal("profile openid email", SpinelOauth::LineProvider.new("", "", true).scope_text)
end

SpinelOauthTest.test "the token request, and the ID token sent to be verified" do
  transport = SpinelOauth::FakeTransport.new
  sign_in(transport, "{\"sub\":\"U1\"}")
  token = transport.fake_requests[0]
  assert_equal("POST", token.request_verb)
  assert_equal("https://api.line.me/oauth2/v2.1/token", token.request_url)
  assert_equal(
    "grant_type=authorization_code&code=c&redirect_uri=https%3A%2F%2Fapp.example%2Fauth%2Fline%2Fcallback" \
    "&client_id=1234567890&client_secret=sec&code_verifier=ver",
    token.request_form_body
  )
  profile = transport.fake_requests[1]
  assert_equal("POST", profile.request_verb)
  assert_equal("https://api.line.me/oauth2/v2.1/verify", profile.request_url)
  assert_equal("id_token=h.p.s&client_id=1234567890", profile.request_form_body)
end

SpinelOauthTest.test "a profile's address is never taken as verified, and may be missing" do
  full = sign_in(SpinelOauth::FakeTransport.new,
                 "{\"iss\":\"https://access.line.me\",\"sub\":\"U1234567890abcdef\",\"aud\":\"1234567890\"," \
                 "\"exp\":1800003600,\"iat\":1800000000,\"name\":\"Taro Line\"," \
                 "\"picture\":\"https://profile.example/a\",\"email\":\"taro@example.com\"}").grant_profile
  assert_equal("U1234567890abcdef", full.profile_uid)
  assert_equal("Taro Line", full.profile_name)
  assert_equal("taro@example.com", full.profile_email)
  refute(full.profile_email_verified?)
  assert_equal("https://profile.example/a", full.profile_image_url)
  bare = sign_in(SpinelOauth::FakeTransport.new, "{\"sub\":\"U1\"}").grant_profile
  assert_equal("", bare.profile_email)
  assert_equal("", bare.profile_image_url)
end

SpinelOauthTest.test "an ID token LINE refuses, or does not send, stops the sign-in" do
  transport = SpinelOauth::FakeTransport.new
  transport.queue_answer(200, "{\"access_token\":\"tok\",\"id_token\":\"h.p.s\"}")
  transport.queue_answer(400, "{\"error\":\"invalid_request\",\"error_description\":\"IdToken expired.\"}")
  assert_equal("the profile request was answered 400: invalid_request: IdToken expired.", refusal(transport))
  transport.queue_answer(200, "{\"access_token\":\"tok\"}")
  assert_equal("the token answer has no id_token", refusal(transport))
end

SpinelOauthTest.summary
