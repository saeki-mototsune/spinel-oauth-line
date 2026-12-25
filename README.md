# spinel-oauth-line

Sign-in with LINE for [Spinel](https://github.com/matz/spinel) and
[CyberTrain](https://github.com/saeki-mototsune/CyberTrain): a provider for
[spinel-oauth](https://github.com/saeki-mototsune/spinel-oauth).

In a CyberTrain application, `cybertrain generate oauth line`
([how](https://github.com/saeki-mototsune/spinel-oauth#in-a-cybertrain-application))
adds this package and everything around it. Without CyberTrain:

```toml
[dependencies]
spinel-oauth = { git = "https://github.com/saeki-mototsune/spinel-oauth", ref = "v0.1.0" }
spinel-oauth-line = { git = "https://github.com/saeki-mototsune/spinel-oauth-line", ref = "v0.1.0" }
```

```ruby
require "spinel-oauth-line"

provider = SpinelOauth::LineProvider.new(client_id, client_secret)
```

## Setting up LINE

In the LINE Login channel at the
[LINE Developers Console](https://developers.line.biz/console/):

- The client id is the Channel ID, the client secret the Channel secret.
- LINE Login tab, Callback URL: `https://app.example.com/auth/line/callback`.
- The channel is open to its own members alone until it is published.

The provider asks for `profile openid`, which needs no application to LINE.

To be given people's addresses as well, apply for the channel's email address
permission (Basic settings, OpenID Connect; it asks for a screenshot of the
screen that tells people why the address is collected). Once it is granted, pass
`true`: `LineProvider.new(client_id, client_secret, true)`.

## What it gives

The profile is read from the ID token, which LINE's own verify endpoint checks.
LINE does not document whether an address is confirmed, so the profile says it is
not verified. A CyberTrain application asks for an address, with LINE's filled in
when there is one, and mails a code to it before making a user.

## Development

`script/test` runs the tests against a checkout of spinel-oauth beside this
one, under Ruby and under Spinel.

## License

MIT, see [LICENSE](LICENSE).
