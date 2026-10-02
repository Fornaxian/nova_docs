+++
title = "Reporting abuse"
weight = 10
+++

There are two ways to report abusive content on Nova: Through the report
button on the download page, and through e-mail. For serious and urgent cases
you should always use e-mail. The report button is meant for tip-offs, e-mail is
for reporting serious TOS violations.

## E-Mail reporting

To report files through e-mail you need to send a message to
[abuse@nova.storage](mailto:abuse@nova.storage). The message must contain
some specific content to be accepted:

* Enter a subject line explaining what type of content the report is about and
  who it is from.

* Explain who you are in the message.

* Explain why the file breaks Nova's content policy. Include the specific
  name of the category listed here: [disallowed
  contents](/content_policy/#disallowed-content-types).

* Prove that you have the rights to remove this file. This means proving that
  you own the file, that you are depicted in it or that the file is illegal in
  the EU or USA.

* Include the download links to the file in a clear and non-obfuscated manner.
  The reported download links need to be complete and valid. The links need to
  look like this: https://nova.storage/d/abcd1234

If your message does not meet these rules, it will not be accepted. You will
receive an automated reply explaining why your report was not accepted. Do not
repeatedly send the same report, we will block your e-mail address.

## Mailserver configuration

In order to properly process the mails we receive, we have to set some rules for
what can be sent to the abuse address:

* Messages are categorized based on their contents. Make sure the report
  contains a description of the type of content and that it mentions one of the
  abuse categories listed above. The abuse mailbox only accepts reports written
  in English.

* Do not add attachments to your e-mail reports. Only the e-mail body is checked
  for download links. The message scanning system will not check your
  attachments, download links within the attached files are not detected.

* Do not obfuscate the Nova links.

* The e-mail must include a
  [Message-ID](https://en.wikipedia.org/wiki/Message-ID) header. The Message-ID
  is used to reference messages in our system, mails without a Message-ID are
  not processed. If you don't know what a Message-ID is, don't worry about it,
  nearly all e-mail clients include it in their sent messages.

* The abuse system uses e-mail addresses for authentication so we need to be
  wary of [message spoofing](https://en.wikipedia.org/wiki/Email_spoofing). To
  combat this we require both
  [DKIM](https://en.wikipedia.org/wiki/DomainKeys_Identified_Mail) and
  [SPF](https://en.wikipedia.org/wiki/Sender_Policy_Framework) validation before
  we can accept e-mails. If either of these checks fail we assume the message
  was spoofed and it goes straight to the spambox. If your message is vulnerable
  to spoofing then the bot will not reply to your message because we don't want
  to send e-mails to spoofed addresses.

* Only send abuse reports to
  [abuse@nova.storage](mailto:abuse@nova.storage). Messages sent to any
  other e-mail address are ignored.

* Do not repeatedly send reports about files which have already been removed in
  the past. We will block your e-mail address if this happens.

If you are not sure if your mailserver is configured correctly, then you can try
the spam test at [mail-tester.com](https://www.mail-tester.com/) and
[AboutMy.email](https://aboutmy.email/). Send an e-mail to the address listed on
the sites and it will tell you if your mailserver is configured right. Pay
attention to the SPF, DKIM and DMARC results.

If your abuse report is rejected for one of the above reasons then you will
receive a reply with instructions on how to fix it.
