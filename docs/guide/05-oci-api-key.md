---
title: Oracle API key
description: Make the API key that lets the scripts create your server on Oracle.
type: tutorial
---

# 5. Oracle API key

Starts from: you are signed in to the Oracle Cloud Console (chapter 1)
and Docker works (chapter 4).
Time: 5 minutes.
Cost: nothing.

An **API key** is a pair of files that lets a program act on your Oracle
account without your password. The server script in chapter 6 uses it to
create your server. Oracle keeps the public half. You keep the private
half, in the folder `~/.oci/`, and tell nobody.

## Steps

1. In the Console, click your profile icon (top right), then
   **User settings**.
    - **Expect:** a page with your name and the tabs **Details**, **My
      groups**, **My requests**, **My resources**, **Tokens and keys**,
      **Saved passwords**, **Security**, **Tags**.

2. Click the **Tokens and keys** tab.
    - **Expect:** a section **API keys** with a button **Add API key**.

3. Click **Add API key**.
    - **Expect:** a panel **Add API key** with **Generate API key pair**
      already selected.

4. Click **Download private key**.
    - **Expect:** a file named like
      `you@example.com-2026-11-24T15_45_53.371Z.pem` in your downloads
      folder. Oracle shows it once. You do not need the public key file.

5. Move the private key into `~/.oci/` and lock it. Replace
   `FILE` with the file's name.
    - `mkdir -p ~/.oci && mv FILE ~/.oci/ && chmod 600 ~/.oci/FILE`
    - **Expect:** no output.

6. In the panel, click **Add**.
    - **Expect:** a panel **Configuration file preview** with a text like
      the one below. Your values differ. `region=` is your home region
      from chapter 1.

    ```
    [DEFAULT]
    user=ocid1.user.oc1..aaaaexample
    fingerprint=12:34:56:78:9a:bc:de:f0:12:34:56:78:9a:bc:de:f0
    tenancy=ocid1.tenancy.oc1..aaaaexample
    region=us-example-1
    key_file=<path to your private keyfile>
    ```

7. Click **Copy**. Paste the text into a new file `~/.oci/config`
   in a text editor. Replace the whole `key_file=` line with the full path
   of the private key, for example
   `key_file=/home/you/.oci/you@example.com-2026-11-24T15_45_53.371Z.pem`.
   Save, then run `chmod 600 ~/.oci/config`.
    - **Expect:** no output.

8. Run `T=$(sed -n 's/^tenancy=//p' ~/.oci/config)`.
    - **Expect:** no output.

9. Run `I=ghcr.io/oracle/oci-cli:20261118`.
    - **Expect:** no output.

10. Run
    `docker run --rm -v ~/.oci:$HOME/.oci:ro -e HOME $I iam tenancy get --tenancy-id $T`.
    - **Expect:** JSON with `"name"` set to your tenancy name. The first
      run downloads Oracle's tool image.
    - **If not:** an error instead of JSON: the fingerprint or `key_file=`
      in `~/.oci/config` does not match the key you added. Check both.

## Check

The command in step 10 prints your tenancy name.

Next: [6. Create the server](06-create-server.md)
