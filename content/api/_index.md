+++
title = "API documentation"
weight = 30
+++

Nova has a REST API which can do everything the website can do, because the
website uses it too. The API lives at:

```
https://nova.storage/api
```

Every path in this documentation comes after that address, so `GET /user` is a
GET request to `https://nova.storage/api/user`.

The API is split into these parts:

 * [Filesystem](/api/filesystem/): upload, download, list, move, delete and
   share files
 * [Account](/api/user/): registration, login, account settings and statistics
 * [Remote sync](/api/remote_sync/): copy files from and to other storage
   services on Nova's servers
 * [API keys](/api/session/): create and delete API keys, and what the
   permissions of a key mean
 * [OAuth login for apps](/api/oauth/): let users log in to your app without
   giving it their password
 * [Billing](/api/billing/): subscription plans, invoices and transactions
 * [Miscellaneous](/api/misc/): server status, speed test and QR codes

If you only want to manage your files, you probably don't need the API at all.
Rclone, FTP and S3 are described in the [filesystem guide](/filesystem/).

## Authentication

Requests are authenticated with an API key. You can create one on the [API keys
page](https://nova.storage/user/api_keys). Send the key as the password of HTTP
Basic authentication. The user name is ignored and can be left empty:

```
curl -u ":$NOVA_KEY" https://nova.storage/api/user
```

Without a tool which does this for you, the header looks like this, with
`:` and the key encoded as base64:

```
Authorization: Basic OmM3ZDhjYTVkLTNiMGUtNGIwYS05YTVlLTBmNmYwYzdhMWIyMg==
```

A key can also be sent as a Bearer token. That is how apps which log their
users in with [OAuth](/api/oauth/) send it:

```
Authorization: Bearer c7d8ca5d-3b0e-4b0a-9a5e-0f6f0c7a1b22
```

A key can be limited in what it is allowed to do, and in which directories it
works. See [API keys](/api/session/) for the permissions. Each endpoint in this
documentation lists the permission it needs.

A key expires when it has not been used for 30 days. Every request renews it.

The website itself sends its key in a cookie called `nova_auth_key`. Other
clients should use the header.

| Status | `value`                   | Meaning                                              |
|--------|---------------------------|------------------------------------------------------|
| 401    | `authentication_required` | The endpoint needs a key and the request had none    |
| 401    | `authentication_failed`   | The key does not exist, was deleted or has expired   |
| 403    | `key_permission_denied`   | The key does not have the permission which is needed |

## Requests

Parameters are sent in the query string of the URL, or in the body as a form.
Both `application/x-www-form-urlencoded` and `multipart/form-data` work. The
API does not read JSON bodies. Where a parameter holds a list or an object, its
value is a string of JSON.

 * Booleans are `true` or `false`.
 * Times are in RFC 3339 format, like `2026-10-02T15:04:05Z`.
 * Sizes are in bytes.
 * Amounts of money are in micro-euro: `1000000` is €1.
 * If a parameter is sent more than once, only the first value counts.
 * The body of a request can be 5 MB at most. File uploads are the exception.

Every endpoint which answers to GET also answers to HEAD.

The API does not send CORS headers. A web page on another site can't call it
from the browser.

## Responses

Responses are JSON, unless the endpoint returns a file. An endpoint which has
nothing to return answers with status 200 or 201 and one of these:

```json
{"success": true, "value": "ok", "message": "The requested action was successfully performed"}
```

```json
{"success": true, "value": "created", "message": "The submitted resource was created"}
```

Responses are compressed when the `Accept-Encoding` header of the request has
`gzip` or `zstd` in it.

## Errors

An error has an HTTP status of 400 or higher and this body:

```json
{
	"success": false,
	"value": "path_not_found",
	"message": "No file or directory found with this path"
}
```

`value` is the name of the error. It does not change, so this is the field to
check in your code. `message` is meant for people and can change.

Some errors have an `extra` object with details, like the name of the parameter
which was wrong:

```json
{
	"success": false,
	"value": "string_out_of_range",
	"message": "A string parameter you passed was either too short or too long",
	"extra": {"field": "password", "min_len": 5, "max_len": 50, "len": 3}
}
```

When the parameters of a request are checked, every problem is reported at
once. The error is then `multiple_errors`, with the list in `errors`. This is
also what you get when only one parameter was wrong:

```json
{
	"success": false,
	"value": "multiple_errors",
	"message": "This API endpoint can return multiple errors which need to be checked individually. See the errors array",
	"errors": [
		{
			"success": false,
			"value": "missing_field",
			"message": "A required field was not sent with this request. See extra for more information",
			"extra": {"field": "text"}
		}
	]
}
```

These errors can come from any endpoint. The errors which belong to one part
of the API are listed on the page of that part.

| Status | `value`                    | Meaning                                                       |
|--------|----------------------------|---------------------------------------------------------------|
| 400    | `multiple_errors`          | One or more parameters are wrong, see `errors`                |
| 400    | `missing_field`            | A required parameter is missing                               |
| 400    | `invalid_email_address`    | A parameter is not an e-mail address                          |
| 400    | `field_contains_illegal_character` | A parameter has a character in it which is not allowed |
| 404    | `not_found`                | The thing which was asked for does not exist                  |
| 422    | `string_out_of_range`      | A parameter is too short or too long                          |
| 422    | `integer_parse_failed`     | A parameter is not a number                                   |
| 422    | `integer_out_of_range`     | A number is too low or too high                               |
| 422    | `bool_parse_failed`        | A parameter is not `true` or `false`                          |
| 422    | `time_parse_failed`        | A time is not in RFC 3339 format                              |
| 422    | `enum_parse_failed`        | A parameter is not one of the allowed values, which are in `extra.allowed_values` |
| 422    | `uuid_parse_failed`        | A parameter is not a valid ID                                 |
| 422    | `json_parse_failed`        | A parameter is not valid JSON                                 |
| 422    | `utf8_string_parse_failed` | A parameter or the path is not valid UTF-8                    |
| 422    | `too_many_map_entries`     | A list or object has too many entries, the limit is in `extra.max` |
| 429    | `ip_rate_limit_reached`    | Too many requests from this IP address, see below             |
| 500    | `internal`                 | Something went wrong on our side                              |
| 503    | `temporarily_unavailable`  | The server could not answer in time. Nothing is wrong with the request, try it again |

## Rate limits

Requests to the [filesystem](/api/filesystem/) are limited per account. For
every TB of storage in the subscription an account can make 6000 read requests
and 3000 write requests per minute. The Free plan gets 300 and 150. Above that
the API answers with status 429 and the error `rate_limit_reached`, and S3 with
503 `SlowDown`.

Every path a request looks up counts. A rename is a read and a write, and an
S3 request which deletes a thousand keys is a thousand writes.

The limit is that of the owner of the files. Requests are counted for the
account which makes them, or for the owner when the client is not logged in.
FTP and S3 requests count together with those to the API.

On the other endpoints an IP address can make 6000 requests per minute. Above
that the API answers with status 429 and the error `ip_rate_limit_reached`.

Logging in and registering have their own limits, which are on the
[account](/api/user/) page.
