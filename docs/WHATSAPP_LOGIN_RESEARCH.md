# Phone codes by WhatsApp: options and cost

Researched 2026-12-31. Nothing is built. "Not confirmed" means that no source we could read settles it.

**Decided 2026-12-31: Fazpass**, with Firebase's SMS as the second choice for people without WhatsApp. There is no registered
business yet, so start with Fazpass's "WA Generic OTP", if they accept a person. The comparison below had an own account at Meta
as the cheapest way, but that needs business papers to grow.

## Fazpass without a registered business

| | WA Generic OTP | WhatsApp Official OTP | WA Unofficial OTP |
|---|---|---|---|
| Sender that the customer sees | Fazpass | Mapalus | A random number |
| WhatsApp Business account of our own | No | Yes | No |
| Papers | Only the Fazpass account, see below | NIB and NPWP uploaded, company name the same as on both, and a business that Meta has verified | Only the Fazpass account |
| Without a registered business | **Perhaps, ask** | **No** | Perhaps, but do not use: a login code from a random number looks like fraud |

From [Fazpass's documentation][faz-docs] and its [WhatsApp registration form][faz-form].

- **The Fazpass account:** the [sign-up form][faz-signup] asks for a company name, company size and, for Indonesia, a "Company NPWP" number. The
  form itself checks only that the number is filled in. A person's NIK now serves as their NPWP once it is activated ([DDTC][nik]), but
  that Fazpass accepts a personal one is not confirmed. Its [terms][faz-terms] name no papers and do not say that a client must be a company.
- **An NIB for a person** (NIB perseorangan) needs no company: it is made at oss.go.id with a KTP, and is free ([DDTC][nib]). With it the
  official route may open. Meta asks for a document that proves "your business is registered" ([Meta][meta-docs]); Indonesian guides say
  that a personal NIB is accepted ([Digital Holic][digitalholic]), Meta does not say so itself.
- **PT Perorangan** is a company with one owner, about Rp 50,000 to register ([DDTC][pt]).

### What else changes with Fazpass

- **Fazpass can make and check the code** (`/v1/otp/request` and `/v1/otp/verify`), so we store no codes. We still need our own limits on
  sending, and must keep which number belongs to which `otp_id`.
- **It charges for codes that did not arrive** (sent, undelivered and rejected). Meta charges only for delivered ones.
- **Prepaid.** What is left of the balance is not paid back when the agreement ends. The minimum top-up is not published.
- **The price is only in its dashboard.** Its blog says Rp 300 to 500.
- **Fixed IP address:** it asks for our server's address before the integration. Supabase's functions have none ([Supabase][no-ip]). If
  Fazpass insists, we need a proxy server with a fixed address, which costs extra.
- **Its Flutter SDK** is not needed; our function calls the REST API, so the key stays on the server.

### Ask Fazpass

1. Do you accept a person without a company, with a personal NPWP (NIK)?
2. May such an account use WA Generic OTP for a published app, not only for testing? The documentation lists it under testing too.
3. What do one code and the smallest top-up cost, with VAT?
4. Is the IP address list required? Our server has no fixed address.
5. With a personal NIB, can we move to the official sender later?

## Why look at this

- Firebase's SMS to Indonesia costs $0.34 per code; the first ten a day are free ([Google][gcp]).
- Both real tries failed with error 39, both to a Tri number (`REMAINING_WORK.md`, section D). We blamed the operator, but a
  developer forum also ties this error to too many tries with one number. A number that is not Tri is still untested.

## What fits this project

Firebase cannot send its codes by WhatsApp, so our own server has to send and check them. Login can still stay on Firebase
(ADR-0012): the database trusts only `phone_number` in Firebase's token, and Google documents this pattern for another way
of checking numbers ([Google][pnv-signin]):

1. An edge function asks Fazpass to make a code and send it by WhatsApp.
2. The person types the code and the function has Fazpass check it.
3. The function finds or creates the Firebase account with that number and returns a custom token.
4. The app signs in with `signInWithCustomToken`. For a Google account that adds a number, the function sets the number on
   that account and the app renews its token.

`set-role` already has the service account and the signing library. The change is one function, one table, `AuthRepo`, and
the texts and an SMS button on the two code screens. The rules in the database can stay.

**Check first:** Google says the token has the number "associated with the account, if present" ([Google][claims]). That a
number set by our server also appears there after a custom token is not tested.

## Options

Price is for one code to a +62 number. $1 is taken as about Rp 17,800.

| Option | Price | Sender | Verdict |
|---|---|---|---|
| **Fazpass** | Rp 300 to 500, by its own blog | Fazpass, or Mapalus with papers | **Chosen** |
| Meta Cloud API, own account | Rp 356.65, Rp 396 with VAT; no monthly fee to a reseller | Mapalus | Later, once there is a registered business |
| Kirimin Gateway (beta) | Rp 500 | Kirimin's number | Reserve; login codes through its API not confirmed |
| Verihubs | Only on request | Not confirmed | Reserve |
| Twilio Verify | $0.05 (about Rp 890) plus Meta's price | Own account needed anyway | Dearer, and no less work |
| Supabase Auth by WhatsApp | Twilio's price | Own account needed anyway | No: means moving login away from Firebase |
| Customer sends us the code | Free to receive | Mapalus | No, see below |
| OTP Space | Rp 70 to 100 | Not confirmed | No: far below Meta's own price, so perhaps not the official API. Its site was down |
| Firebase SMS (now) | $0.34, about Rp 6,000 | Google | Keep as the second choice |

Not WhatsApp, but related:

- **Firebase Phone Number Verification** asks the operator instead of sending a code: $0.108, about Rp 1,900. It covers Telkomsel
  and Indosat (IM3, Tri), and Google documents only Android ([Google][pnv]).
- **Citcall** calls the phone, and the code is in the caller's number: from Rp 165 ([Citcall][citcall]).

### Cost of 1,000 codes

| Route | About |
|---|---|
| Meta, own account | Rp 396,000 |
| Kirimin Gateway | Rp 500,000 |
| Twilio Verify | Rp 1,250,000 |
| Firebase number check | Rp 1,900,000 |
| Firebase SMS | Rp 6,000,000 |

Meta's prices in rupiah for Indonesia do not change on 2027-01-01 ([Meta][meta-price]). The amount itself comes from resellers that quote
Meta's price list ([Kirimin][kirimin], [Cekat][cekat]); we did not open the list. Meta charges only for delivered messages.

## What an own Meta account needs

- A Meta business account with a payment method, and a phone number for the sender. Use another number than the support one.
- An approved "authentication" message template. Meta requires this kind for codes.
- Business verification with papers such as the NIB or NPWP, up to 14 working days ([Kirimin][kirimin-req]). Sending can start before that,
  to 250 people a day; verified it is 2,000 and grows by itself ([Meta][limits]). Whether an unverified business may already send login codes is not confirmed.
- On Android the code can fill itself in; iOS suggests it from iOS 26. A "copy code" button works on both ([Meta][auth-tpl]). Start with that.

## Risks

- **We become responsible for the sending.** Now Firebase guards it. Our function needs few guesses, limits per number and per IP
  address, and only +62. How long a Fazpass code lives, and how many guesses it allows, is not confirmed. `AuthRepo.codeWait` is in the app, so it does not stop someone who goes around it.
- **Some people have no WhatsApp**, or it is on another phone. So the SMS stays.
- **The customer sending us the code** looks free, but Meta leaves out the phone number of people who use a WhatsApp username, unless
  we had contact in the last 30 days ([Meta][bsuid]). The number is the one thing we need.
- **Privacy policy:** it must say that the number goes to Meta, and to the reseller if there is one.

## Next steps

1. Send one SMS to a Telkomsel, Indosat or XL number. It shows whether SMS works as the second choice.
2. Test with one account whether the token has a number that the server set.
3. Ask Fazpass the five questions above.
4. Build it, and record the change in ADR-0012.

[faz-docs]: https://dashboard.fazpass.com/documentation
[faz-form]: https://forms.gle/po8Zb8AWmwgqJG8LA
[faz-signup]: https://dashboard.fazpass.com/register
[faz-terms]: https://fazpass.com/terms-and-conditions/
[nik]: https://news.ddtc.co.id/berita/nasional/1808095/belum-punya-npwp-begini-cara-daftar-dengan-aktivasi-nik-di-coretax
[nib]: https://news.ddtc.co.id/literasi/tips-trik/44273/cara-ajukan-izin-usaha-umk-orang-perseorangan-risiko-rendah-di-oss
[pt]: https://news.ddtc.co.id/literasi/tips-trik/1802455/cara-daftarkan-pt-perorangan-secara-online-biayanya-cuma-rp50000
[meta-docs]: https://www.facebook.com/business/help/159334372093366
[digitalholic]: https://digitalholic.id/artikel/verifikasi-bisnis-meta
[no-ip]: https://supabase.com/docs/guides/troubleshooting/why-supabase-edge-functions-cannot-provide-static-egress-ips-for-whitelisting-3d78b0
[gcp]: https://cloud.google.com/identity-platform/pricing
[pnv]: https://firebase.google.com/docs/phone-number-verification/pricing
[pnv-signin]: https://firebase.google.com/docs/phone-number-verification/android/sign-in
[claims]: https://firebase.google.com/docs/rules/rules-and-auth
[meta-price]: https://developers.facebook.com/documentation/business-messaging/whatsapp/pricing
[limits]: https://developers.facebook.com/documentation/business-messaging/whatsapp/messaging-limits
[auth-tpl]: https://developers.facebook.com/documentation/business-messaging/whatsapp/templates/authentication-templates/authentication-templates
[bsuid]: https://developers.facebook.com/documentation/business-messaging/whatsapp/business-scoped-user-ids
[kirimin]: https://kirimin.id/en/whatsapp-pricing/
[kirimin-req]: https://kirimin.id/en/cara-daftar-whatsapp-business-api/
[cekat]: https://cekat.ai/en/blog/harga-whatsapp-api-indonesia-2026
[citcall]: https://www.citcall.com/

Other sources: [Twilio Verify prices](https://www.twilio.com/en-us/verify/pricing),
[Twilio's WhatsApp sender rule](https://www.twilio.com/docs/verify/whatsapp),
[Supabase phone login](https://supabase.com/docs/guides/auth/phone-login),
[Verihubs](https://verihubs.com/pricing), [OTP Space](https://otpspace.com/) (search result only) and Fazpass
([1](https://fazpass.com/blog/whatsapp-otp/otp-whatsapp-murah/), [2](https://fazpass.com/blog/authentication/api-otp-murah/), search
results only).
