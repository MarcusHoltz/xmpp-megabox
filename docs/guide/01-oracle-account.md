---
title: Oracle Cloud account
description: Make the Oracle Cloud account your server runs on.
type: tutorial
---

# 1. Oracle Cloud account

Starts from: you know which items of [Before you start](00-secrets.md) you need.
Time: depends on Oracle's email and account setup.
Cost: nothing. Oracle may place a temporary hold on your card.

Your server runs on Oracle Cloud's **Always Free** tier: resources Oracle
gives every account at no charge, for the life of the account.

## Steps

1. Open <https://www.oracle.com/cloud/free/>.
    - **Expect:** heading "Oracle Cloud Free Tier", buttons "Start for
      free" and "Sign in to Oracle Cloud".

2. Click **Start for free**.
    - **Expect:** page "Oracle Cloud Free Tier Signup" with a section
      "Account Information".
    - Oracle's rule on that page: "One Oracle Cloud Free Trial or Always
      Free account is permitted per person."

3. In **Billing Country/Territory**, pick your country.
    - **Expect:** the field's help text says: "Home region will be
      selected later in the sign up process".

4. Fill in **First Name** and **Last Name**.

5. Fill in **Email** with an address you read. Oracle sends
   account warnings there, including the idle warnings in chapter 2.
    - Oracle permits one cloud account per email address.

6. If an **I am human** button shows, click it and complete the
   CAPTCHA.

7. Click **Verify my email**.
    - **Expect:** an email with subject "Confirm your Oracle cloud
      account".
    - **If not:** check your spam folder. The link is valid for 30
      minutes; after that, start again at step 1.

8. In that email, click **Click Here**.
    - **Expect:** the sign-up page opens again.

9. Enter a **password** twice. Oracle's rules: at least 8
   characters, with 1 lowercase, 1 uppercase, 1 number and 1 special
   character; at most 40 characters; no first name, last name, email
   address, spaces, or `` ` ~ < > \ ``.

10. Create a **cloud account name** and write it down.
    - The sign-in page asks for it: "Your cloud account name is the
      account name you chose when you signed up. It is not your username
      or email."

11. Select a **Home Region**, the one nearest you.
    - It is permanent: "You can't change this after signing up."
    - Your free server can only be created there: "You must create the
      Always Free compute instances in your home region."
    - A full home region delays your server: Oracle may answer "out of
      host capacity" until it has room (chapter 6, "Out of host
      capacity").

12. Read the Terms of Use and click **Continue**. Enter your
    address and phone number and click **Continue**.

13. Click **Add payment verification method**, then **Credit
    Card**. Enter your card and click **Finish**.
    - Oracle's docs: "You might see a small, temporary charge on your
      payment method. This is a verification hold that will be removed
      automatically."

14. Accept the terms and click **Start my free trial**.
    - **Expect:** once your account is set up, the browser opens the
      Oracle Cloud Console, and a welcome email arrives.

## Check

The Oracle Cloud Console is open in your browser and you are signed in.

Next: [2. Idle servers and Pay As You Go](02-idle-reclamation.md)
