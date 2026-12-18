+++
title = "Filesystem guide"
weight = 20
+++

## Pricing

The storage and data transfer of each plan are listed on the [home
page](/#subscription-plans).

Every time you create or remove a file your account's storage usage will be
updated. This can take some time. If your account's storage is full you will no
longer be able to upload anything to the filesystem.

If you need more than your plan includes, turn on usage based billing in the
[subscription
settings](https://nova.storage/user/subscription/metered_billing). Storage
above your plan is then charged at €4 per TB per month, and data transfer at €1
per TB. You can view what you were charged in the [transaction
log](https://nova.storage/user/subscription/transactions).

Downloads of your files count towards your data transfer, also when someone
else downloads them. See [how the egress traffic limit
works](/questions_and_answers/#how-does-the-egress-traffic-limit-work).

### Metadata storage cost

Files and directories stored in the filesystem also use space in the database.
To account for this we added an extra rule when counting space usage. All files
under 10000 bytes will be rounded up to 10000 bytes. All directories in the
filesystem will also use 10000 bytes of storage space. There are a couple of
reasons why this rule was put into place:

* Storing metadata like file names and permissions costs space in the database.
  Database storage is much more expensive than bulk data storage.
* If directories were free to store, you could theoretically store unlimited
  amounts of data in directory names and not pay for it.
* Accounts with lots of small files and directories slow down database
  maintenance processes.
* Directories on other filesystems like ext4 also use storage space. Typically
  that's 4 KiB, so 10 kB is comparable in that regard.

To put the pricing into perspective: Storing 10 kB on Nova costs
€0,00000002. For €1 a month you can store 50 million directories.

## Directory sharing

Files in the filesystem are private by default. Only you can access them
from your own account. Files and directories can be shared by clicking the
`Share` button in the toolbar while inside the directory, or by clicking the
pencil icon next to the directory in the file viewer.

Shared directories and files will have a shared icon next to them in the file
manager. Clicking that icon will open the shared link. You can also copy the
shared link directly with the `Copy link` button in the toolbar.

A directory can also be shared with a password instead of with everyone who has
the link. Add one under **Password permissions** in the Sharing tab. Visitors
of the shared link are asked for the password. To let them skip that, add it to
the link: `https://nova.storage/d/abcd1234?password=your-password`. A link like
that also gets a preview in chat apps, a link without the password does not.

To make a temporary link, give the password an expiry date and copy its link
with the **Copy link** button. The password stops working after that date.
Remove the password to disable the link sooner.

If a shared file gets reported for breaking the [content
policy](/content_policy) your ability to share files from your account may be
taken away.

## Limits

Here is a quick overview of the filesystem's limits:

 * Max 1000000 files per directory
 * Max file size is 100 GB
 * File/directory names can be up to 255 bytes long
 * Path names can be up to 4095 bytes long
 * You can have a maximum of 64 nested directories
 * Requests are limited per minute, to 6000 reads and 3000 writes for every TB
   of storage in your subscription. See [rate limits](/api/#rate-limits)
 * The filesystem does not support hard or symbolic links, this might change
   later

When traversing a path, Nova requests one directory at a time from the
database. This means that filesystem operations will get slower the more nested
directories you have. Keep that in mind when organizing your files.

## Client integrations

There are three ways to access your filesystem from outside the web interface.

### Rclone

Nova uses the same filesystem API as pixeldrain, so it works with rclone's
built-in `pixeldrain` backend, available since rclone version 1.68. You only
have to point the backend at Nova's API endpoint instead of pixeldrain's, see
[Configuring the remote](#configuring-the-remote) below.

You can install rclone [from the site](https://rclone.org/downloads/). It's also
available in most software repositories. The backend documentation is on [the
rclone website](https://rclone.org/pixeldrain/). Note that it is written for
pixeldrain and does not mention Nova, so use the endpoint from our instructions
rather than the defaults listed there.

A few example use cases of rclone are:

 * Mount Nova as a network drive with [rclone
   mount](https://rclone.org/commands/rclone_mount/) (instructions below)
 * Create a backup of your local storage with [rclone
   sync](https://rclone.org/commands/rclone_sync/)
 * Perform a two-way sync with [rclone
   bisync](https://rclone.org/commands/rclone_bisync/) (bisync is experimental
   tech, don't use with important data)

#### Configuring the remote

Run `rclone config` to start the interactive configuration prompt and follow
these steps:

 1. Press `n` to create a new remote.
 2. Enter the name `Nova`. This will be the name you use to address the remote
    in rclone commands. You can choose a different name if you want to.
 3. When asked which storage provider you want to use, enter `pixeldrain`. This
    is correct: Nova uses the same API, so it uses the same rclone backend.
 4. For `api_key`, enter an API key from the [API keys
    page](https://nova.storage/user/api_keys).
 5. For `root_folder_id`, press enter to accept the default `me`. This is your
    personal directory. To use a shared directory instead, enter its directory
    ID here.
 6. When asked `Edit advanced config?`, answer `y`. **This step is required**,
    the endpoint setting is an advanced option and you will not be asked for it
    otherwise.
 7. For `api_url`, enter `https://nova.storage/api`. The default value points at
    pixeldrain, so if you skip this your files will end up on the wrong service.
 8. Press enter through the remaining advanced options to accept their defaults,
    then confirm the new remote.

When you're done, the remote should look like this in your rclone config file
(`rclone config file` will tell you where it lives):

```
[Nova]
type = pixeldrain
api_key = <your API key>
api_url = https://nova.storage/api
```

You can also set the endpoint per command with the `--pixeldrain-api-url` flag,
or through the `RCLONE_PIXELDRAIN_API_URL` environment variable.

To check that the remote works, run `rclone lsd Nova:` to list the directories
in your filesystem.

#### Rclone upload performance issue

Under some circumstances rclone has trouble with reaching full upload speed when
using the HTTP2 protocol (which is enabled by default). This is due to a [bug in
the Go runtime](https://github.com/golang/go/issues/37373). If you are
experiencing this then it might help to add the `--disable-http2` flag to your
rclone commands.

#### Rclone mount systemd service example

To automatically mount your Nova filesystem when logging in to your Linux OS you can
use a systemd user service.

This assumes you have already configured a remote with the name `Nova`, as
described in [Configuring the remote](#configuring-the-remote). The name of the
remote will be the name of the network drive as well.

Create a text file with these contents at the path
`$HOME/.config/systemd/user/rclone@.service`. You may have to create the parent
directories yourself.

```
[Unit]
Description=rclone: Remote FUSE filesystem for cloud storage config %i
Documentation=man:rclone(1)
After=network-online.target
Wants=network-online.target
AssertPathIsDirectory=%h/%i
StartLimitBurst=5

[Service]
Type=simple
ExecStart=rclone mount \
    --config=%h/.config/rclone/rclone.conf \
    --vfs-cache-mode full \
    --vfs-cache-max-age 720h \
    --vfs-cache-min-free-space 50G \
    --vfs-write-back 10s \
    --dir-cache-time 10m \
    --log-level INFO \
    --transfers 10 \
    --file-perms 0700 \
    --dir-perms 0700 \
    %i: %h/%i

KillSignal=SIGINT
TimeoutStartSec=600
Restart=on-failure

[Install]
WantedBy=default.target
```

Once the file is in place, reload your systemd config with `systemctl --user
daemon-reload`. Then you can start your network drive with `systemctl --user
enable rclone@Nova.service --now`, where `Nova` is the name of your
rclone remote (replace with the name of your own remote if necessary). This will
create a directory called `Nova` in your home which will contain your
network drive. If it doesn't work, you can check the logs with `journalctl
--user -u rclone@Nova`.

If you can't get it to work you can always ask for help on our [Discord
community](https://discord.gg/NhUuF9vz38).

### FTPS

The filesystem also supports FTPS, both anonymously and with an account. The FTP
server is hosted at `nova.storage` on port `990`. The encryption mode used is
`Implicit FTP over TLS`. Here is an example configuration in FileZilla:

![FTP configuration](/filesystem_ftp_login.webp)

When using FileZilla please make sure you have the "Data transfer mode" set to
Binary. If you do not do this FileZilla will corrupt your files if it does not
detect the file type correctly. This can happen if you have files without a file
extension. Data transfer mode can be found in the Settings screen under
Transfers > FTP: File Types. Set to "Binary" to prevent FileZilla from
corrupting your data.

There are two different ways to log in to the FTP server:

#### Read-write personal directory

To connect to your personal directory you need to enter your account's username
as username in the FTP client. The password needs to be an API key from the [API
keys page](https://nova.storage/user/api_keys). If you connect now you will be able to access your
personal directory (called `/me`). Here you can upload and download to your
heart's desire.

#### Read-only shared directory

To access a shared directory in read-only mode you need to enter the directory
ID as username in your FTP client. The directory ID can be found at the end of a
shared directory URL. Example: `https://nova.storage/d/6m6r7854Ubzt491q4AJuCb`,
in this case `6m6r7854Ubzt491q4AJuCb` is the directory ID. The ID is
case-sensitive. The password must be left empty.

### S3

You can use any directory in your filesystem as an Amazon S3 bucket. This lets
you use Nova with backup tools, NAS devices and other programs which support
S3. S3 access is available with a subscription.

To create credentials, open the settings of a directory with the edit button,
go to the Sharing tab and add a password under **Password permissions**. The
password is your secret key, and the name of the bucket is also your access
key. The password's permissions decide what S3 clients can do with it: give it
only read permission to hand out read-only access, or leave out delete
permission for a backup tool which should never remove anything. You can add a
password for every device or person, and removing a password revokes its access
right away. Give each password a label to remember what it's for, the settings
show when it was last used. Passwords need to be 8 to 50 characters long, the
Generate button creates a random one for you.

Use these settings in your S3 client:

| Setting          | Value                                                |
|------------------|------------------------------------------------------|
| Endpoint         | `https://s3.nova.storage`                            |
| Bucket           | The bucket name shown in the S3 access section       |
| Access key       | The same as the bucket                               |
| Secret key       | One of the directory's passwords                     |
| Region           | `us-east-1`, any other value works too               |
| Addressing style | Path style                                           |

The directory ID works in both places too. As a bucket name it is
case-sensitive, which clients like Proxmox Backup Server don't accept.

For rclone, the native backend described above works better with Nova than S3
does. If you want to use S3 anyway, this is the configuration:

```
[NovaS3]
type = s3
provider = Other
endpoint = https://s3.nova.storage
access_key_id = <bucket>
secret_access_key = <password>
list_url_encode = true
```

The AWS command line tools need to be told to use path style addressing:

```
aws configure set default.s3.addressing_style path
aws --endpoint-url https://s3.nova.storage s3 ls s3://<bucket>/
```

For restic, put the bucket name in the `AWS_ACCESS_KEY_ID` environment
variable, the password in `AWS_SECRET_ACCESS_KEY`, and use a repository path
like `s3:https://s3.nova.storage/<bucket>/restic`.

#### Presigned URLs

A presigned URL gives temporary access to a single object to people who don't
have the password, for downloading or for uploading. The S3 SDKs and tools like
rclone can make them:

```
rclone link --expire 1h NovaS3:<bucket>/file.zip
```

 * A URL is valid for 7 days at most. It stops working earlier when the password
   it was signed with expires or is removed.
 * The URL has to be signed with signature version 4. In boto3 you need to ask
   for that with `Config(signature_version="s3v4")`.
 * To share a whole directory, use a [temporary link](#directory-sharing)
   instead.

#### Public buckets

When the **Link permissions** of a directory allow reading, everyone can list
the bucket and download objects from it without signing the request, at
`https://s3.nova.storage/<bucket>/<key>`. Uploading and deleting always needs a
password. To make only a part of a bucket public, share that subdirectory. It
has its own bucket name.

Scripts in HTML files don't run, so this can't be used for hosting web apps.

#### Differences from Amazon S3

Nova is a real filesystem, not an object store. Object keys are stored as
paths, and that comes with some differences from Amazon S3:

 * A directory can hold at most 1000000 files and directories. Amazon S3 has no
   such limit, so spread large numbers of objects over multiple directories
   (prefixes).
 * Keys have to be valid paths: no empty parts like `a//b`, no `.` or `..`
   parts and no slash at the start. The length limits of the filesystem apply
   too.
 * Deleting the last object in a directory also removes the directory, just
   like a prefix disappears in S3.
 * Only path style addressing is supported.
 * Conditional writes with `If-None-Match: *` or `If-Match` work for uploads,
   but not for copies.
 * Multipart uploads are joined into one file when they complete. This reads
   the uploaded parts back, which counts towards your transfer limit, and it
   can take a moment for large files. The ETag of the result is the MD5 of the
   whole file instead of the multipart ETag Amazon uses. Until then the parts
   are kept in a `.s3_multipart` directory in the bucket. S3 clients don't see
   it, and it stays there when it is empty.
 * Object metadata is limited to 2 KB. Modification times are stored in
   milliseconds, but rclone gets its own timestamps back exactly.
 * Anyone with a password gets the access a shared directory gives: files which
   were blocked because of an abuse report can't be downloaded through S3.
 * Versioning, object locking, ACLs, bucket policies, CORS, tagging, storage
   classes and lifecycle rules are not supported.

## Filesystem API

The filesystem has a REST API, which is the one the website uses too. It is
described in the [API documentation](/api/filesystem/).
