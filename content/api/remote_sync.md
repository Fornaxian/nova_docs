+++
title = "Remote sync"
weight = 25
+++

A remote sync copies files between one of your directories and another storage
service, using [rclone](https://rclone.org/). It runs on Nova's servers, so it
keeps going when you close the website. Remote sync is only available on paid
plans.

 * An import copies from the other service into the directory, an export the
   other way around.
 * Files which are already at the destination with the same size and
   modification time are skipped. A remote sync which stopped can be started
   again and continues where it was.
 * An account can run two remote syncs at a time, on its own directories only.
 * The remote sync counts towards the rate limits, the storage limit and the
   egress of the account, the same as running rclone yourself.

## POST /user/remote_sync

Starts a remote sync.

Permission: `filesystem_read` for the directory, `filesystem_write` too for an
import, and `account_read`. The remote sync gets a key of its own with those
permissions, which is deleted when it ends.

| Parameter   | Required | Value                                                                    |
|-------------|----------|--------------------------------------------------------------------------|
| `direction` | yes      | `import` or `export`                                                     |
| `directory` | yes      | ID of the directory, or `me` for the home directory                     |
| `type`      | yes      | The other service, see the table below                                   |
| `path`      | no       | Path on the other service. For `s3` and `b2` it starts with the bucket, for `azureblob` with the container |
| `sync`      | no       | `true` deletes files at the destination which do not exist at the source. Without it nothing is removed |
| `remember`  | no       | `true` keeps the credentials, so a [restart](#post-userremote_syncidrestart) doesn't need them again |
| Options     | no       | The options of the service, from the table below                         |

The options have the names rclone gives them, the
[rclone documentation](https://rclone.org/overview/) has a page about each
service. Other options are ignored.

| `type`       | Options                                                          |
|--------------|------------------------------------------------------------------|
| `s3`         | `provider`, `endpoint`, `region`, `access_key_id`, `secret_access_key` |
| `b2`         | `account`, `key`                                                 |
| `azureblob`  | `account`, `key`                                                 |
| `sftp`       | `host`, `port`, `user`, `pass`, `key_pem`                        |
| `ftp`        | `host`, `port`, `user`, `pass`, `tls`, `explicit_tls`            |
| `webdav`     | `url`, `vendor`, `user`, `pass`                                  |
| `pixeldrain` | `api_key`, `api_url`, `root_folder_id`                           |
| `pixeldrain_files` | `api_key`, `albums`                                        |

Passwords are sent as they are, not obscured the way rclone stores them in its
config file. `key_pem` can keep its line breaks, it doesn't have to be on one
line like in rclone's config file.

Nova has the same API as pixeldrain, so `pixeldrain` also syncs with
another Nova account: set `api_url` to `https://nova.storage/api` and
`api_key` to a key of that account. Without `api_url` it is pixeldrain.
The key needs `account_read`, rclone checks it with
[GET /user](/api/user/#get-user). `path` starts in the home directory of the
key. A key which only works in one
directory needs that directory's ID in `root_folder_id`, and a shared
directory can be copied with its ID there and no key.

`pixeldrain_files` imports the files and albums of a pixeldrain account, the
ones outside its filesystem. Nova copies those itself, without rclone. It only
works as an import without `sync`, and has no `path`. `api_key` is a key of the
pixeldrain account with the `file_read` permission. With `albums=true` every
album becomes a directory with the title of the album, and only the files which
are in no album go in the directory itself. Without it all files of the account
go in the directory.

Nothing in the directory is replaced. A file which is already there with the
same SHA-256 hash is skipped. When its name is taken by other contents the file
gets its pixeldrain ID in its name, like `photo (abc123).jpg`. A slash in a
name becomes an underscore.

```
curl -u ":$NOVA_KEY" \
    -d direction=import -d directory=6m6r7854Ubzt491q4AJuCb \
    -d type=s3 -d provider=Cloudflare \
    -d endpoint=https://example.r2.cloudflarestorage.com \
    -d access_key_id=... -d secret_access_key=... \
    -d path=my-bucket/photos \
    https://nova.storage/api/user/remote_sync
```

The response has status 201 and [the remote sync](#the-remote-sync-object).
Wrong credentials don't fail the request: the remote sync starts, fails within
seconds, and has the error of rclone in `error`.

| Status | `value`                         | Meaning                                         |
|--------|---------------------------------|-------------------------------------------------|
| 403    | `remote_sync_paid_plans_only`   | The account is on the free plan                 |
| 403    | `remote_sync_not_own_directory` | The directory belongs to someone else           |
| 400    | `remote_sync_not_a_directory`   | `directory` is a file, or a path                |
| 400    | `remote_sync_import_only`       | `pixeldrain_files` with `direction=export` or `sync=true` |
| 409    | `remote_sync_running`           | Two other remote syncs of the account are still running |

## POST /user/remote_sync/{id}/restart

Runs a remote sync which is not running again, with the same settings. It
takes the place of the previous run in the list.

Options in the request replace the saved ones. The credentials were only saved
when the remote sync was started with `remember=true`, otherwise they have to
be sent again. `remember` can be changed here too.

```
curl -u ":$NOVA_KEY" -d secret_access_key=... \
    https://nova.storage/api/user/remote_sync/7f4e2c60-.../restart
```

The response is [the remote sync](#the-remote-sync-object). The errors are the
same as for starting one.

## PUT /user/remote_sync/{id}

Changes the settings of a remote sync which is not running. It takes the same
parameters as [starting one](#post-userremote_sync) and doesn't start it: use
[restart](#post-userremote_syncidrestart) for that.

Options which are left out are removed, except the saved credentials: those
are never sent back, so a credential which is left out keeps its saved value.
Changing `type` removes them all.

The response is [the remote sync](#the-remote-sync-object). A running remote
sync gives `remote_sync_running`.

## GET /user/remote_sync

Lists the remote syncs of the account, the newest first. A remote sync stays
in the list for 30 days, or until it is deleted.

A key only sees the remote syncs of the directories it can read.

```
curl -u ":$NOVA_KEY" https://nova.storage/api/user/remote_sync
```

The progress of a running remote sync is saved every second, so there is no
use in asking more often than that.

## DELETE /user/remote_sync/{id}

Cancels the remote sync when it is running, it stops within a few seconds. A
remote sync which is not running is deleted from the list.

```
curl -u ":$NOVA_KEY" -X DELETE https://nova.storage/api/user/remote_sync/7f4e2c60-...
```

## The remote sync object

```json
{
	"id": "7f4e2c60-babe-11f0-8de9-0242ac120002",
	"direction": "import",
	"sync": false,
	"directory": "6m6r7854Ubzt491q4AJuCb",
	"directory_path": "/me/Photos",
	"remote": "s3:my-bucket/photos",
	"type": "s3",
	"path": "my-bucket/photos",
	"options": {
		"provider": "Cloudflare",
		"endpoint": "https://example.r2.cloudflarestorage.com",
		"access_key_id": "..."
	},
	"remember": false,
	"status": "running",
	"stats": {
		"bytes": 52428800,
		"totalBytes": 104857600,
		"speed": 10485760,
		"eta": 5,
		"transfers": 12,
		"totalTransfers": 25,
		"errors": 0
	},
	"error": "",
	"started": "2026-11-05T16:10:30Z",
	"updated": "2026-11-05T16:10:35Z"
}
```

| Field    | Meaning |
|----------|---------|
| `type`, `path`, `options` | The other service, what a restart uses. `options` never has the credentials |
| `directory_path` | The path of the directory when the last run started. It doesn't follow a rename until the next run |
| `remember` | Whether the credentials were saved |
| `started` | When the last run started |
| `status` | `running`, `finished`, `failed`, `cancelled`, or `interrupted` when the server stopped. Restart an interrupted remote sync to continue it |
| `stats`  | The progress, rclone's [core/stats](https://rclone.org/rc/#core-stats) object. `null` until the first update. The totals grow while rclone is still listing the source |
| `error`  | The last error rclone reported. A remote sync can finish with errors for some files |
