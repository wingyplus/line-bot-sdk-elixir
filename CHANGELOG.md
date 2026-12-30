# Changelog
All notable changes to this project will be documented in this file.


## v0.4.0 - 2026-12-30
### Added
* Add `:path` and `:handler` options to `LINE.Bot.Webhook.Plug`, and the `LINE.Bot.Webhook.Handler` behaviour
* Update LINE API: add `acquireEndTimestamp` and `expirationDay` to `CouponCreateRequest` and `CouponResponse` in the Messaging API, and make `endTimestamp` optional when creating a coupon

## v0.3.0 - 2026-10-16
### Added
* Group modules per LINE API group
### Fixed
* Fields with `format: uri` are now decoded as strings instead of raising `UndefinedFunctionError` on a missing `Uri` model (#8)

## v0.2.0 - 2026-09-01
### Added
* Update usages guide

## v0.1.0 - 2026-09-01
### Added
* Generate and sync all API clients from line-openapi
