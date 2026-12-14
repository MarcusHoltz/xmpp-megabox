#!/usr/bin/env bash
cd "$(dirname "$0")" || exit 1
SELF="$PWD/$(basename "$0")"
D=$(sed -n 's/^DOMAIN=//p' .env 2>/dev/null | tail -n 1)
MUC=conference.$D
S_START=''

if [ -z "${NO_COLOR:-}" ] && { [ -t 1 ] || [ "${ADMIN_IN_FZF:-}" = 1 ]; }; then
	B=$'\e[1m' DIM=$'\e[2m' RED=$'\e[31m' GRN=$'\e[32m' YEL=$'\e[33m'
	CYA=$'\e[36m' REV=$'\e[7m' HID=$'\e[8m' R=$'\e[0m'
else
	B='' DIM='' RED='' GRN='' YEL='' CYA='' REV='' HID='' R=''
fi

if [ -z "${ADMIN_SETUP_STATUS:-}" ]; then
	if ADMIN_SETUP_STATUS=$(mktemp -d "${TMPDIR:-/tmp}/admin-setup.XXXXXX"); then
		ADMIN_SETUP_CREATED=1
		export ADMIN_SETUP_STATUS
	else
		ADMIN_SETUP_STATUS=
	fi
fi
WZ_STATUS=$ADMIN_SETUP_STATUS
ADMIN_SETUP_PID=$BASHPID
admin_cleanup() {
	[ -t 0 ] && stty echo
	if [ "${ADMIN_SETUP_CREATED:-0}" = 1 ] && [ -n "${WZ_STATUS:-}" ] && [ "${BASHPID:-}" = "$ADMIN_SETUP_PID" ]; then
		rm -rf "$WZ_STATUS"
	fi
}
trap admin_cleanup EXIT

ROWDATA=$(cat <<'EOF'
id s_trouble
in main
label Something is wrong
note start here: walks through a problem
tags help broken problem error fix panic trouble diagnose cannot doesn't
help Step-by-step checks for the usual problems: someone cannot log in, a
help lost phone, messages to another server, a group chat, a stranger's
help account, the server down, certificate warnings.
id s_accounts
in main
label Accounts
note add, invite, reset, disable, delete, roles, devices
tags users people members jid
help Everything about the accounts on DOMAIN.
id s_sessions
in main
label Sessions and other servers
note who is online, sign out, federation
tags connected online clients federation s2s c2s
help Who is connected now, and the links to other servers.
id s_rooms
in main
label Group chats
note rooms, occupants, members
tags muc rooms groups channels conference
help The group chats on MUC.
id s_invites
in main
label Invites
note new link, pending links, revoke one
tags invitation signup link token
help Invite links that have not been used yet.
id s_server
in main
label Server
note status, self-checks, errors, shell
tags prosody health uptime memory version logs
help The server itself: is it running, its own checks, its error log,
help and Prosody's shell for anything this menu does not cover.
id s_logs
in main
label Logs
note container logs, logins, fail2ban, traffic report, Grafana
tags logs logging journal journalctl observability slim full goaccess grafana fail2ban sshd
help The server's logs at every OBSERVABILITY level: any container's
help lines (also live), logins to the server, fail2ban, the geo and
help blocklist refreshes, disk use; at slim and full failed chat logins,
help new and removed accounts, port-443 connections and the traffic
help report; Grafana at full. Chapter 16.
id s_circles
in main
label Circles
note people who see each other and share a chat
tags circles groups team family contacts roster default everyone
help Circles (Snikket's word): every member has every other member as a
help contact, and the circle's group chat in their bookmarks. New people
help from an admin's invite join the default circle, so their list is not
help empty on day one (chapter 11).
id s_setup
in main
label Setup
note install and configure: Oracle, domain, email, features
tags wizard setup install configure configuration deploy env values oracle domain ssh email signup bridges profiles features
help Install and configure this server from your computer: the values make
help deploy needs, one row each, with the live check and the guide's text.
help With no domain set in .env the menu starts here; ./admin.sh setup opens
help it directly. On a running server the same rows change features and
help bridges, then make deploy applies them.
id setup_oracle
in s_setup
label Oracle account and API key
note Oracle Cloud account and the API key the deploy uses
tags wizard oracle cloud oci tenancy api key pem fingerprint region account make server
runs a check: ~/.oci/config and its key file
runs when asked: moves the key into ~/.oci, writes ~/.oci/config, saves OCI_* to .env
changes ~/.oci/config and its key (mode 600), and .env OCI_CONFIG OCI_TENANCY OCI_USER OCI_FINGERPRINT OCI_REGION OCI_KEY_FILE
fails "no key file" or "not a private key": download the private key again from Oracle.
help The Oracle Cloud account (a card check at sign-up) and the API key
help row 5 uses to make the server. The row reads ~/.oci/config
help and says what is wrong. e moves the downloaded .pem into ~/.oci and
help writes the config from the pasted preview; c asks Oracle one
help read-only question; m is the guide's own text.
id setup_domain
in s_setup
label Domain
note your chat addresses end in it
tags wizard domain dns a record srv records wildcard ip address chat name
runs a check: DOMAIN is a domain name or an IPv4 address
runs when asked: compares its A record with SERVER_IP; lists the DNS records to add
changes .env, the domain key
fails "points at ... not ...": the A record is not the server's address yet; DNS can take a while.
help The part after @ in every address, and the name on the certificate.
help At your DNS company its A record points at SERVER_IP (the address
help row 5 saves). No domain: type the server's IP instead; that also
help saves PROFILES=calls,web when .env has no PROFILES line (blogs and
help Movim need a name). e checks it and saves it in .env; c compares the
help A record with SERVER_IP, then lists every DNS record to add, with
help your domain and address filled in (guide chapters 6 and 7).
id setup_ssh
in s_setup
label SSH password
note password of user debian on the Oracle server
tags wizard ssh password debian login server hash
runs a check: 16 or more characters, typed twice
changes .env SSH_PASSWORD_HASH (and SSH_PASSWORD when one is made)
fails "OpenTofu made the Oracle server": not changed; a new hash plans a new server.
help The password of the user debian on the Oracle server, set when the
help server is made. Type one (16 or more characters) or let the row make
help one. .env keeps the hash; one it makes is kept too, so you can read
help it later. Not needed with your own server (row 7).
id setup_email
in s_setup
label Admin email
note Let's Encrypt and the server's contact
tags wizard admin email contact letsencrypt certificate
changes .env ADMIN_EMAIL
help Any address you read. Let's Encrypt uses it for the certificates,
help and the server shows it to other servers and apps as its contact.
help e checks it and saves ADMIN_EMAIL.
id setup_server
in s_setup
label Oracle server setup
note makes the server and saves its address
tags wizard oracle server create make instance a1 tofu opentofu capacity out of host capacity ip server_ip ssh key debian image
runs a check: rows 1 and 3 are done, .env OCI_* match ~/.oci/config
runs when asked: docker compose build runner; ssh-keygen; the Debian image download and its SHA-512
runs when asked: tofu init; tofu state list; tofu apply per availability domain until Oracle has room
runs ssh debian@SERVER_IP, up to 5 minutes
changes On Oracle (after you type yes): a bucket, the Debian image, a network, one A1 server.
changes .env SERVER_IP OCI_AD_INDEX; deploy/.cache (key, image, logs); deploy/terraform.tfstate
fails "Out of host capacity": Oracle has no free A1 now; the row keeps trying (guide chapter 6).
help Makes the Oracle A1 server (2 OCPU, 12 GB RAM, 100 GB disk, Debian
help 13) with OpenTofu and saves its address as SERVER_IP. Needs rows 1
help and 3. e says what each part does and asks first: the deploy tools
help image, the SSH key, the Debian image (about 340 MB, once), then the
help list of what it creates and yes. Oracle is often full ("Out of host
help capacity"): it tries every availability domain, waits 5 minutes and
help tries again; Ctrl+C stops, e again continues. A server OpenTofu
help already made is found, not made again. c reads OpenTofu's state and
help logs in over SSH. Not needed with your own server (row 7).
id setup_signup
in s_setup
label Signup page with a gate
note email confirmation and Cloudflare Turnstile
tags wizard signup gated smtp turnstile email page registration
runs a check: SMTP login (sends no mail) and the Turnstile secret with Cloudflare
changes .env SIGNUP SMTP_* TURNSTILE_*
fails "email login failed": the SMTP host, port, user or password is wrong; curl's error is on the last line.
help A signup page on join.DOMAIN: a person confirms their email and
help passes a Cloudflare Turnstile check, then gets an account. Needs an
help email account that can send (SMTP) and Turnstile keys. Off means
help SIGNUP is closed, invite or open. e enters it or turns it off.
id setup_ownserver
in s_setup
label Own server or home box
note instead of Oracle: login and address
tags wizard own server home box vps relay cgnat ssh server_ip
runs a check: SSH login with the deploy key
runs when asked: ssh-keygen; ssh-copy-id to SERVER_SSH and RELAY
changes .env SERVER_SSH SERVER_IP RELAY
changes deploy/.cache/ssh (the deploy key), ~/.ssh/authorized_keys on the server
fails "no login": the deploy key or the login is wrong; guide chapter 19.
help Your own server or a box at home instead of Oracle. SERVER_SSH is
help the login the deploy uses (user@address), SERVER_IP the address people
help connect to. A home box behind CGNAT also needs a relay VPS (RELAY).
help With this on, rows 1, 3 and 5 are not needed. e enters it or turns it off.
help After saving, e makes the deploy key if there is none and puts it on
help the server (asks for that login's password once), then checks the login.
id setup_bridges
in s_setup
label Bridges
note Signal, WhatsApp, Telegram and other networks
tags wizard bridges signal whatsapp telegram discord matrix mattermost steam irc matterbridge
changes .env BRIDGES, and adds or removes bridges in PROFILES
help Reach people on Signal, WhatsApp, Telegram and other networks from
help your XMPP account. Pick the networks here; each person signs in from
help their own chat app later. Saved in .env as BRIDGES, with bridges added
help to PROFILES. Numbers or names switch them; s saves.
id setup_features
in s_setup
label Features
note calls, web, social, tor, i2p, bridges
tags wizard features profiles calls web social tor i2p bridges
changes .env PROFILES
help Parts of the server you switch on or off: calls, web (port 443 and
help chat in a browser), social (blogs and Movim), tor, i2p, bridges. No
help PROFILES line means calls, web and social. Numbers or names switch
help them; s saves.
id setup_countries
in s_setup
label Countries
note country filter and threat blocklist
tags wizard countries country geo geoblock filter blocklist block firewall geo_countries
changes .env GEO_COUNTRIES BLOCKLIST
help Only people and servers in the countries you list can connect
help (GEO_COUNTRIES, two-letter codes like US,CA); a threat blocklist then
help drops known attackers inside them (BLOCKLIST, on unless off). Tor and
help I2P are not filtered; no IPv6; no chats with servers abroad. Run
help make deploy from inside the list. e enters it or turns it off.
id setup_observability
in s_setup
label Observability
note which logs the server writes: off, slim or full
tags wizard observability logs logging access log goaccess slim off full failed logins grafana
changes .env OBSERVABILITY
help off: the logs this stack always wrote (Prosody errors, the bot
help check, coturn). slim adds web and port-443 access logs (IP, page,
help browser), Prosody at info and failed chat logins with their IP.
help full adds Grafana dashboards over an SSH tunnel: those logs with
help country and network, every host log line (sshd, sudo), Prosody
help metrics. All kept for RETENTION (full: not never). Saved in .env
help as OBSERVABILITY (no line for off). e steps to the next level.
help Apply with make deploy from your computer: make up on the server
help does not add or remove the geo timer or the front page text.
id setup_retention
in s_setup
label Retention
note how long files, history and logs are kept
tags wizard retention keep delete expire history archive files uploads logs days weeks years never
changes .env RETENTION
help One period for uploaded files, message and group chat history, and
help logs: <n>d, <n>w or <n>y from 1d to 100y, or never (not with
help OBSERVABILITY=full). No line means 2w. Saved in .env as RETENTION;
help make deploy applies it.
id setup_welcome
in s_setup
label Welcome message
note one chat message each new account gets from the server
tags wizard welcome message greeting new account links mumble voice text motd
changes .env WELCOME_MESSAGE
help One chat message from the server (your domain) to each account
help made after it is set, once, at signup. $username and $host are
help filled in. Accounts made before, and accounts made with
help prosodyctl adduser (Accounts, Add), do not get it. - removes it.
help Saved in .env as WELCOME_MESSAGE; make deploy applies it.
id setup_next
in s_setup
label What is left
note progress and the next step
tags wizard finish next remaining deploy done make deploy
runs a check: counts the required rows from .env
changes Nothing.
help Says which required values are still missing and what to run next.
help When they are set, from this folder on your computer: make deploy
help (guide chapter 7). It copies the settings to the server.
id about
in main
label How this menu works
note keys, search, colours
tags help keys usage manual
help Keys, search and what the marks mean (the same as ./admin.sh --help).
id tr_login
in s_trouble
label Someone cannot log in
note checks the account, then offers the fix
tags login password wrong not-authorized authentication failed forgot disabled locked out sign in
runs prosodyctl shell user list DOMAIN '^NAME$'
runs a check: is the account disabled (usermanager.user_is_enabled)
runs prosodyctl shell user activity JID
runs prosodyctl shell c2s show JID
changes Nothing, unless you take the fix it offers (enable, or a reset link).
help Asks for the account, then shows: does it exist, is it disabled, when
help it was last online, is it online now.
help Then what the app's error means:
help   not-authorized: wrong password; send a password reset link.
help   temporary-auth-failure: too many failed logins from one address
help   (5 per 30 s). Over port 443, Tor and I2P every app shares one
help   address, so one stranger's failures block them all; it clears
help   about 30 s after the failures stop. Port 5222 is not affected.
help   "Account disabled": it is disabled; enable it.
help   cannot connect at all: see "The server is down".
id tr_lost
in s_trouble
label A phone or laptop was lost or stolen
note sign it out for good
tags lost stolen device phone laptop revoke compromised hacked thief
runs prosodyctl shell user clients JID
runs prosodyctl passwd JID   (password on stdin)
changes After you confirm: a new password; every app of the account is
changes signed out at once and needs the new password.
help Lists the account's apps (clients), then sets a new password.
help Why a password and not "Revoke a device": an app that signs in with
help the password logs straight back in after a revoke. Only a new
help password stops it. Then give the person the new
help password for their other devices, or send a reset link.
id tr_federation
in s_trouble
label Messages to another server do not arrive
note pings it, shows the link to it
tags federation s2s remote-server-not-found remote-server-timeout other server domain contact offline undelivered
runs prosodyctl shell xmpp ping DOMAIN OTHER
runs prosodyctl shell s2s show OTHER
changes Nothing.
help Asks for the other server's domain (the part after @), pings it from
help DOMAIN and shows the connections to it.
help   pong: the servers talk; check the contact (subscribed, not blocked, spelled right).
help   remote-server-not-found: no DNS for that domain, or a typo.
help   remote-server-timeout: it does not answer (down or blocked).
help   policy-violation or not-allowed: that server refuses us.
id tr_room
in s_trouble
label Someone cannot join a group chat
note who is in it, who is banned
tags muc room join forbidden banned registration-required members-only not-authorized password item-not-found conflict nickname full
runs prosodyctl shell muc occupants ROOM
runs prosodyctl shell muc affiliations ROOM
changes Nothing.
help Asks for the room, shows who is in it and its affiliations (owners,
help admins, members, outcasts = banned). What the app's error means
help (XEP-0045):
help   forbidden: banned (an outcast).
help   registration-required: members-only room, and not a member.
help   not-authorized: the room has a password.
help   conflict: someone else in the room uses that nickname.
help   service-unavailable: the room is full.
help   item-not-found: no such room (or it is locked).
id tr_stranger
in s_trouble
label An account I do not know appeared
note list accounts and pending invites
tags spam abuse stranger unknown signup registered who made
runs prosodyctl shell user list DOMAIN
runs prosodyctl shell invite list DOMAIN
changes Nothing.
help Lists every account and every invite not used yet. Accounts come
help from invite links (chapter 11) or, with SIGNUP=gated, the signup
help page. Then use Accounts, "Disable an account" (reversible) or
help "Delete an account", and revoke invites you did not mean to send.
id tr_down
in s_trouble
label The server is down or apps cannot connect
note container, Prosody, errors, connections
tags down offline connection refused timeout cannot connect unreachable crashed not running
runs docker compose ps prosody --format 'table {{.Service}}\t{{.State}}\t{{.Status}}'
runs prosodyctl status
runs docker compose logs --tail 30 prosody
runs prosodyctl shell c2s count
changes Nothing.
help Shows whether the prosody container runs, whether Prosody answers,
help its recent errors and how many apps are connected.
help If the container is not running: run make deploy from your desktop
help (chapter 7); it brings the server back as the repo says.
help If it runs and apps still cannot connect: Server, "Self-checks".
id tr_cert
in s_trouble
label Certificate or TLS warnings in an app
note checks the certificate and its renewal
tags certificate cert tls ssl expired untrusted invalid self-signed lego renew https
runs prosodyctl check certs
runs docker compose logs --tail 10 certs
changes Nothing.
help Prosody's certificate check, then the last lines of the certs
help service, which renews the certificate on its own. Its log says when
help the next renewal can run.
help "Not valid for server-to-server connections to <bridge>" is
help expected (chapter 22); anything about the main domain is not.
id acct_list
in s_accounts
label List accounts
note every account
tags users names all jid who has an account
runs prosodyctl shell user list DOMAIN
changes Nothing.
help Every account on DOMAIN, one per line, then the count.
id acct_add
in s_accounts
label Add an account
note name and password; refuses a deleted name
tags new user create register make account
runs a check: was NAME@DOMAIN ever deleted (mod_tombstones store)
runs prosodyctl adduser JID   (password on stdin)
runs prosodyctl shell circle list DOMAIN
runs prosodyctl shell circle add DOMAIN ID JID   (unless you answer -)
changes A new account with role prosody:member, in the circle you pick.
help Asks for a name and a password (twice, not shown). A name that was
help deleted before is refused: its old contacts would get "gone" from it
help (mod_tombstones). The password goes in on stdin, never on the
help command line. Then asks for a circle: Enter puts it in default, -
help in none.
fails "was deleted before": pick another name. "could not check": is
fails Prosody running? (Server, "Status").
id acct_invite
in s_accounts
label Invite link for a new account
note one week, works once
tags invite signup link new user register
runs prosodyctl shell circle list DOMAIN
runs prosodyctl shell invite create_account DOMAIN --group ID   (no --group for -)
changes A new invite link; anyone with it can make one account, which
changes joins the circle you pick.
help A link that makes one account: valid one week, works once
help (chapter 11). Send it to the person; their app opens it. Revoke it
help under Invites if it goes to the wrong person. Asks for a circle
help first: Enter for default, an id, or - for none. The new account sees
help the circle's members as contacts at its first login.
id acct_reset
in s_accounts
label Password reset link
note one day, for one account
tags forgot password reset link recover
runs prosodyctl shell invite create_reset JID
changes A link that lets that account set a new password.
help A link for one account to set a new password, valid one day. The
help old password keeps working until the link is used.
id acct_passwd
in s_accounts
label Set a new password
note signs out every app of the account
tags password change reset passwd lost stolen
danger Every app of that account is signed out at once and needs the new password.
runs prosodyctl passwd JID   (password on stdin)
changes The account's password. Every session closes at once.
help Sets a new password now (twice, not shown; on stdin, never on the
help command line). Every app of the account is signed out at once
help ("Password changed").
id acct_disable
in s_accounts
label Disable an account
note signs them out, blocks login
tags block ban lock suspend stop login kick abuse spam
danger The account is signed out at once and cannot log in until enabled.
runs prosodyctl shell user disable JID
changes The account cannot log in until "Enable an account".
help Signs the account out at once and stops it logging in (its app
help shows "Account disabled"). "Enable an
help account" undoes it.
id acct_enable
in s_accounts
label Enable an account
note lets a disabled account log in again
tags unblock unban unlock allow login restore
runs prosodyctl shell user enable JID
changes The account can log in again.
help Undoes "Disable an account".
id acct_disabled
in s_accounts
label List disabled accounts
note the ones that cannot log in
tags blocked banned locked suspended
runs a check: every account with usermanager.user_is_enabled
changes Nothing.
help "List accounts" does not mark disabled accounts; this asks Prosody
help about each one.
id acct_signups
in s_accounts
label List signup accounts
note made on the signup page or by open signup
tags signup self-signup authentik gated open registered joined new where from
runs a check: usermanager.get_users_with_role signup DOMAIN
changes Nothing.
help Accounts with the role "signup": made on the signup page
help (SIGNUP=gated) or by open signup (SIGNUP=open), not from your
help invites. They are members of the chat signups@conference.DOMAIN.
help Guide chapter 11, "Signups chat".
id acct_role
in s_accounts
label Show or set a role
note member, admin
tags admin operator permissions role rights promote demote
danger The account's permissions change.
runs prosodyctl shell user role JID DOMAIN
runs prosodyctl shell user set_role JID DOMAIN ROLE
changes Only if you type a role: the account's role.
help Shows the role, then asks for a new one (Enter keeps it).
help prosody:member is a normal account; prosody:admin is a server admin.
help The Prosody shell's "help roles" lists them all.
id acct_activity
in s_accounts
label Last activity of an account
note when it was last online
tags last seen login online when
runs prosodyctl shell user activity JID
changes Nothing.
help When the account was last online, or "No activity".
id acct_inactive
in s_accounts
label Accounts inactive for 30 days
note unused accounts
tags unused old stale idle last seen cleanup
runs prosodyctl shell user list_inactive DOMAIN 30d
changes Nothing.
help Accounts that have not been online in 30 days.
id acct_clients
in s_accounts
label Devices of an account
note its apps, how each signs in
tags devices clients apps phone laptop sessions tokens
runs prosodyctl shell user clients JID
changes Nothing.
help Every app (client) that signed in to the account: its ID
help (client/...), first and last seen, and how it signs in
help (password, or a token).
id acct_revoke
in s_accounts
label Revoke a device
note ends one app's token
tags revoke device client token remove app
danger That app loses its access.
runs prosodyctl shell user revoke_client JID client/ID
changes That client's token is revoked and its session closed.
help Takes an ID from "Devices of an account". For an app that signs in
help with a token. An app that signs in with the password is signed out
help but logs straight back in; for that, use
help "Set a new password".
fails "undefined-condition" for a password app: use "Set a new password".
fails "Client not found": copy the ID from "Devices of an account".
id acct_delete
in s_accounts
label Delete an account
note for good; the name is never reusable
tags remove delete erase destroy purge
danger The account and all its data go for good; the name can never be used again.
runs prosodyctl deluser JID
runs prosodyctl shell module reload tombstones DOMAIN
changes The account and its data are gone; the name stays reserved.
help Asks you to type the address again. After the delete it reloads
help mod_tombstones: Prosody 13.0.8 keeps a stale "not deleted" answer,
help and without the reload an invite could take the name again until a
help restart.
id sess_online
in s_sessions
label Who is online
note every connected app
tags online connected clients devices sessions c2s count
runs prosodyctl shell c2s count
runs prosodyctl shell c2s show
changes Nothing.
help How many apps are connected, then one line per app: address, role,
help IP version, status, encryption.
id sess_signout
in s_sessions
label Sign out a user
note closes every connection of one account
tags kick disconnect close sessions logout sign out
danger Every app of that account is disconnected now.
runs prosodyctl shell c2s close JID
changes Its connections close. Nothing stops it logging in again: for
changes that, Disable or Set a new password.
help Closes every connection of one account now.
id sess_s2s
in s_sessions
label Connections to other servers
note federation links now
tags federation s2s remote servers domains connections
runs prosodyctl shell s2s show
changes Nothing.
help Every link between this server and another one: direction (<-- in,
help --> out), the other server, encryption, how it was checked.
id sess_ping
in s_sessions
label Ping another server
note does it answer us
tags ping federation remote-server-not-found remote-server-timeout reach test
runs prosodyctl shell xmpp ping DOMAIN OTHER
changes Nothing.
help Asks for a domain and pings it from DOMAIN: "pong ... in N s", or an
help error such as remote-server-not-found (no DNS, or a typo) or
help remote-server-timeout (it does not answer).
id room_list
in s_rooms
label List group chats
note every room on the server
tags rooms groups muc channels list
runs prosodyctl shell muc list MUC
changes Nothing.
help Every group chat on MUC.
id room_occupants
in s_rooms
label Who is in a group chat
note the people in it now
tags occupants participants members present
runs prosodyctl shell muc occupants ROOM
changes Nothing.
help The people in the room now. A name without @ is on MUC.
id room_members
in s_rooms
label Members of a group chat
note owners, admins, members, banned
tags affiliations owners admins members banned outcast
runs prosodyctl shell muc affiliations ROOM
changes Nothing.
help The room's owners, admins, members and outcasts (banned).
id room_sig_post
in s_rooms
label Post to the signups chat
note shows from the chat, no person's name
tags signups signup announce message warn warning post say broadcast notice
runs a check: the signups chat (mod_muc)
runs a change: one message from the chat itself (mod_muc broadcast)
changes One message in the chat, kept in its history like any other.
help One line to everyone in signups@MUC. It comes from the chat's own
help address, so nobody sees who wrote it. Members who are not in the chat
help now get it from the history when they join. Chapter 11, "Signups chat".
fails "no signups chat": SIGNUP=open or gated makes it, at the next start.
id room_sig_kick
in s_rooms
label Kick from the signups chat
note they leave now, and can come back
tags signups signup kick remove throw out moderate
runs a check: the account's places in the signups chat (mod_muc)
runs a change: role none for each, which kicks them (mod_muc)
changes The account leaves the chat now. It stays a member: its app joins
changes again at the next login. Ban to keep it out.
help Asks for the account (name or address) and kicks it from the chat
help on every device (phone and computer both).
id room_sig_ban
in s_rooms
label Ban from the signups chat
note it cannot join again
tags signups signup ban outcast block kick moderate
danger The account is thrown out of the chat and cannot join it again.
runs a check: the account and its place in the signups chat (mod_muc)
runs a change: affiliation outcast (mod_muc)
changes The account leaves the chat now and cannot join again. Kept
changes across restarts. Undo: "Unban from the signups chat".
help Only accounts on DOMAIN. Refuses an owner of the chat (an admin).
help The account itself keeps working; only the chat is closed to it.
id room_sig_unban
in s_rooms
label Unban from the signups chat
note it can join again
tags signups signup unban pardon outcast allow
runs a check: is the account banned from the signups chat (mod_muc)
runs a change: affiliation member, or none without role signup (mod_muc)
changes A signup (role signup) is a member again; its app joins at the next
changes login. Any other account only loses the ban: it was never a member.
help Undoes "Ban from the signups chat".
id room_sig_topic
in s_rooms
label Topic of the signups chat
note the line members see at the top of the chat
tags signups signup topic subject links mumble voice motd edit
runs a check: the signups chat and its topic now (mod_muc)
runs a change: the chat's topic, set by the chat itself (mod_muc)
changes The chat's topic. Members in the chat see it change at once;
changes the others at their next join. Kept across restarts.
help Shows the topic now, then asks for the new one: one line, Enter
help keeps it, - removes it. The topic shows as set by the chat, not by
help a person.
id inv_list
in s_invites
label Pending invites
note links not used yet, with tokens
tags invites pending tokens links outstanding
runs prosodyctl shell invite list DOMAIN
changes Nothing.
help Every invite link not used yet, with its token. An unused invite
help lets anyone with the link make an account.
id inv_new
in s_invites
label New invite link
note one week, works once
tags invite create signup link
runs prosodyctl shell circle list DOMAIN
runs prosodyctl shell invite create_account DOMAIN --group ID   (no --group for -)
changes A new invite link; anyone with it can make one account, which
changes joins the circle you pick.
help The same as Accounts, "Invite link for a new account".
id inv_revoke
in s_invites
label Revoke an invite
note asks for a token
tags revoke delete cancel invite token
danger That invite link stops working.
runs prosodyctl shell invite list DOMAIN   (is the token pending?)
runs prosodyctl shell invite delete DOMAIN TOKEN
changes That link no longer works.
help Takes a token from "Pending invites". Refuses a token that is not
help pending: Prosody's "invite delete" answers OK for any token.
id circ_list
in s_circles
label List circles
note id, name, how many members
tags circles groups list default
runs prosodyctl shell circle list DOMAIN
changes Nothing.
help Every circle on DOMAIN: its id, its name and how many members it
help has. "default" is made by the server and named DOMAIN.
id circ_members
in s_circles
label Members of a circle
note one address per line
tags members people who circle group
runs prosodyctl shell circle members DOMAIN ID
changes Nothing.
help Asks for the circle's id (List circles), then lists its members.
id circ_new
in s_circles
label New circle
note a name, an id, one group chat
tags create new make circle group team family
runs prosodyctl shell circle create DOMAIN ID NAME
changes A new circle with no members, and its members-only group chat on
changes MUC, named NAME.
help Asks for a name (shown in apps as the contact group and the chat's
help name) and an id (lowercase a-z, 0-9 and -; Enter takes the name in
help lowercase, spaces as -). The name cannot be changed later.
fails "already exists": pick another id (List circles).
id circ_delete
in s_circles
label Delete a circle
note and its chat; contacts stay
tags delete remove erase circle group
danger The circle and its group chat go; members keep each other as contacts.
runs prosodyctl shell circle members DOMAIN ID
runs prosodyctl shell circle delete DOMAIN ID
changes Each member leaves first (the chat goes from their bookmarks), then
changes the circle and its chat are deleted. Contacts stay.
help Shows the members, then asks you to type the id again. Deleting
help "default" stops new people joining a circle; the server makes an
help empty one again at its next start.
id circ_add
in s_circles
label Add an account to a circle
note it gets every member as a contact
tags add join put member circle group
runs prosodyctl shell circle add DOMAIN ID JID
changes The account and every member become contacts of each other, and
changes the chat goes into its bookmarks.
help Asks for the circle's id and the account (a name or a full address
help on DOMAIN). People who were contacts before keep the contact group
help they had.
fails "not an account of DOMAIN": circles hold accounts of this server only.
id circ_remove
in s_circles
label Remove an account from a circle
note contacts stay
tags remove leave kick member circle group
danger The account leaves the circle and its chat; the contacts stay.
runs prosodyctl shell circle remove DOMAIN ID JID
changes The account is no longer a member of the circle or its chat; the
changes chat goes from its bookmarks. Contacts stay on both sides.
help Contacts stay: remove them in the app if needed. While two people
help still share another circle, a removed contact comes back at the next
help login.
id circ_add_all
in s_circles
label Add every account to a circle
note lists them first
tags all everyone existing accounts circle group bulk default
danger Every account not yet in the circle joins it and becomes a contact of every member.
runs a check: the accounts not yet in the circle (groups_internal)
runs prosodyctl shell circle add_all DOMAIN ID
changes Every listed account joins: contacts with every member, the chat in
changes its bookmarks.
help Lists the accounts it will add (bridge bots such as matterbridge
help too), then asks. For family and team sized servers:
help every login checks the account's subscriptions in each circle.
id circ_topic
in s_circles
label Topic of a circle's chat
note the line members see at the top of the chat
tags topic subject chat room circle group links mumble voice motd edit
runs a check: the circle's chat and its topic now (mod_muc)
runs a change: the chat's topic, set by the chat itself (mod_muc)
changes The chat's topic. Members in the chat see it change at once;
changes the others see it at their next join. Kept across restarts.
help Asks for the circle's id, shows the topic now, then asks for the
help new one: one line, Enter keeps it, - removes it. Only members of
help the circle can open its chat and see the topic. Nobody can change
help it from an app (the chat has no owner, admins included): this row
help is the way. Chapter 11, "Topic of a circle's chat".
fails "no chat": the circle has no group chat (made outside this menu).
id srv_status
in s_server
label Status
note running, version, uptime, memory
tags status running version uptime memory health
runs prosodyctl status
runs prosodyctl shell server version
runs prosodyctl shell server uptime
runs prosodyctl shell server memory
changes Nothing.
help Is Prosody running, which version, since when, how much memory.
id srv_containers
in s_server
label Containers
note running, restarting or stopped; the geo timer
tags containers docker compose ps status running stopped restarting health unhealthy services grafana fluent-bit victorialogs victoriametrics timer geoip
runs docker compose ps --all
runs systemctl list-timers xmpp-geoip.timer (OBSERVABILITY=full)
changes Nothing.
help Every container of the stack with its state. "Exited" ones were
help stopped on purpose (a level or profile switched off, or by hand) and
help are listed apart; anything else not "Up", or "Up" but unhealthy,
help restarting or paused, is listed in red at the end. With OBSERVABILITY=full also the monthly geo timer and how its
help last run ended. Grafana's Pipeline dashboard has the log pipeline's
help own counters.
id srv_checks
in s_server
label Self-checks
note config, DNS, certificates
tags check config dns certificates certs srv broken wrong diagnose
runs prosodyctl check config
runs prosodyctl check dns
runs prosodyctl check certs
changes Nothing.
help Prosody's own checks. On this stack "check dns" and "check certs"
help end "Problems found" on a working server; the expected lines are
help listed after the output (and in chapter 22).
id srv_connectivity
in s_server
label Check from outside
note asks observe.jabber.network
tags connectivity outside external reachable ports firewall observe
danger It asks observe.jabber.network, a service run by someone else, to connect to DOMAIN.
runs prosodyctl check connectivity
changes Nothing here; a third party learns this server's name.
help Asks observe.jabber.network to connect to this server from outside,
help on every port, and shows what it saw.
id srv_errors
in s_server
label Recent errors
note Prosody's last log lines
tags log logs errors error messages crash debug journal
runs docker compose logs --tail 50 prosody
changes Nothing.
help Prosody's last 50 log lines. With OBSERVABILITY off it logs errors
help only, so few lines is good; with slim or full it also logs info lines.
id srv_shell
in s_server
label Open the Prosody shell
note everything else; type help
tags shell console prosodyctl expert lua advanced
runs prosodyctl shell
changes Whatever you type there.
help Prosody's own console. "help" lists its sections; quit with Ctrl+D.
id srv_authentik
in s_server
label Authentik admin (SSH tunnel)
note prints the command for your computer
tags authentik signup admin tunnel ssh web akadmin port 9000
changes Nothing: it only prints.
help Authentik (the signup page, SIGNUP=gated) has admin pages on the
help server's port 9000, open only to the server itself. This prints the
help ssh command that brings that port to your computer, and the
help addresses to open. Run the command on your computer, in the repo
help folder; Ctrl+C there closes the tunnel.
id log_container
in s_logs
label Container log
note one service's lines, from before recreates too
tags journal journalctl docker compose logs container service edge prosody anubis coturn fluent-bit victorialogs victoriametrics grafana since
runs journalctl CONTAINER_NAME=PROJECT-SERVICE-1 --since SINCE -n 200
changes Nothing.
help Asks for a service and how far back (Enter: today), then prints the
help last 200 of that container's lines from the system journal. Unlike
help "Recent errors" it keeps lines from before the container was last
help recreated (every deploy), for RETENTION. What a service writes
help depends on OBSERVABILITY (chapter 16).
id log_follow
in s_logs
label Follow a container live
note new lines as they come; Ctrl+C stops
tags follow live tail watch stream real time docker compose logs -f container service
runs docker compose logs -f --tail 20 SERVICE
changes Nothing.
help Asks for a service, prints its last 20 lines, then every new line as
help it is written. Ctrl+C stops it and the menu comes back.
id log_logins
in s_logs
label Logins to the server
note SSH logins and sudo, today
tags ssh sshd sshd-session sudo login host journal journalctl accepted failed password
runs journalctl -t sshd-session -t sshd -t sudo --since today -n 200
changes Nothing.
help The host's own log lines for SSH logins (accepted and failed) and
help sudo since midnight, the last 200. Kept for RETENTION at every level.
id log_fail2ban
in s_logs
label fail2ban log
note addresses blocked after failed SSH logins
tags fail2ban ban banned unban blocked jail sshd locked out
runs tail -n 50 /var/log/fail2ban.log
changes Nothing.
help fail2ban (on Oracle servers; Debian's settings: 5 failed SSH logins
help in 10 minutes block the address for 10 minutes) writes its own file,
help not the journal. This prints its last 50 lines; Ban and Unban lines
help name the address.
id log_chatfail
in s_logs
label Failed chat logins
note account and IP of each failed login; slim and full
tags failed login logins authentication password wrong chat xmpp prosody ip too many throttle temporary-auth-failure log_auth
runs journalctl CONTAINER_NAME=PROJECT-prosody-1 --since SINCE | grep -E 'Failed authentication attempt|Too many failed logins' | tail -n 200
changes Nothing.
help Prosody's "Failed authentication attempt (...) for user ... from IP:"
help lines and "Too many failed logins from" (5 failures in 30 s from one
help address: it answers temporary-auth-failure for about 30 s). Asks how
help far back (Enter: today); the last 200. Over port 443, Tor and I2P
help the IP is the edge's, not the app's. Successful logins carry no IP.
help Needs OBSERVABILITY slim or full.
id log_accounts
in s_logs
label Accounts created or removed
note sign-ups and self-deletions; slim and full
tags account accounts created new registered registration signup removed deleted user prosody
runs journalctl CONTAINER_NAME=PROJECT-prosody-1 --since SINCE | grep -E 'User account created:|Created new account|User removed their account:' | tail -n 200
changes Nothing.
help Prosody's "User account created:" (an app or an invite link),
help "Created new account" (an admin from an app) and "User removed their
help account:" lines. Asks how far back (Enter: today); the last 200.
help Accounts made with admin.sh or prosodyctl write no line. The web
help line for POST /register (Container log, edge) has the IP address.
help Needs OBSERVABILITY slim or full.
id log_stream
in s_logs
label Port-443 connections
note IP, name asked for, where it went, bytes; slim and full
tags 443 stream connection connections tls sni alpn route edge xmpp turns bytes session
runs journalctl CONTAINER_NAME=PROJECT-edge-1 --since SINCE | grep -E ': [0-9a-fA-F.:]+ \[' | tail -n 200
changes Nothing.
help The edge's line for each connection on port 443, written when it
help ends: client IP, [time], the name asked for (SNI), "ALPN", where it
help went (an address such as DOMAIN.prosody:5223 for chat apps), status,
help bytes sent and received, seconds. Connections the country filter
help drops are not logged. Asks how far back (Enter: today); the last
help 200. The traffic report counts these as failed lines. Needs
help OBSERVABILITY slim or full.
id log_goaccess
in s_logs
label Traffic report
note GoAccess page of the last 7 days, in your browser; slim and full
tags goaccess traffic report web visits html browser download countries asn vhost 404 user agents slim
runs on your computer: make report (asks y first), then opens goaccess.html
runs on the server: make -s report-html > /var/tmp/goaccess.html (asks y first)
changes goaccess.html in the repo folder (your computer) or /var/tmp/goaccess.html (server).
help One HTML page from the edge's web lines of the last 7 days: requests
help per web address, country and network (ASN), 404 paths, browsers.
help Run it on your computer, in the repo folder: it shows the command,
help asks y, makes the page on the server over SSH, saves it as
help goaccess.html and opens it in your browser. On the server it writes
help /var/tmp/goaccess.html instead. Fetches the geo files first when
help they are missing. Leaves nothing running. Port-443 lines, bot-check
help lines and nginx errors count as failed lines. Needs OBSERVABILITY
help slim or full. Country and ASN data: IP Geolocation by DB-IP
help (https://db-ip.com), CC BY 4.0.
id log_refresh
in s_logs
label Geo and blocklist refreshes
note daily country list and blocklist: next run, last loads
tags geo country countries filter blocklist refresh timer load watchdog committed refused daily
runs systemctl list-timers --all geo-refresh.timer xmpp-blocklist-refresh.timer
runs journalctl -t geo-load -t geo-refresh -t xmpp-blocklist-load -t xmpp-blocklist-refresh -n 50
changes Nothing.
help The daily country allow list (02:47 UTC) and blocklist (03:17 UTC)
help refreshes: next and last run, then their last 50 log lines: each
help load ("COMMITTED generation ...") and each refused refresh with its
help reason. No good refresh for 3 days adds "last good refresh ... h
help ago"; the last good list stays loaded. Every level (chapter 22).
id log_disk
in s_logs
label Log disk use
note the journal; the full stores when they exist
tags disk space usage size full journal journald victorialogs victoriametrics fluent-bit grafana buffer cap df du
runs journalctl --disk-usage
runs docker run --rm -v ./data:/data:ro du -sh (the four full data folders, when they exist)
runs df -h .
changes Nothing.
help The system journal holds every container's and the host's lines at
help every level: its size, then its cap (10% of the disk, at most 4 GB,
help journald's default; kept for RETENTION). Then the OBSERVABILITY=full
help stores beside their caps: VictoriaLogs 5 GiB, Fluent Bit buffer
help 512 MB, VictoriaMetrics none (only RETENTION); they stay after a
help switch back to slim or off (chapter 16). Then the free space left.
help A full disk stops chat.
id log_geoip
in s_logs
label Refresh geo files now
note DB-IP country and ASN files; make geoip
tags geoip geo country asn dbip db-ip mmdb refresh download timer fluent-bit goaccess
runs make geoip
changes data/geoip/dbip-city-lite.mmdb and dbip-asn-lite.mmdb; restarts fluent-bit when it runs.
help Downloads this month's DB-IP Lite country and network files, which
help the traffic report and (at full) Fluent Bit read. At full a monthly
help timer does it already; its last result is in Server, "Containers".
help Fluent Bit is restarted to load them. A failed download keeps the
help old files.
id srv_grafana
in s_logs
label Grafana (SSH tunnel)
note prints the command for your computer
tags grafana dashboards logs metrics tunnel ssh port 3000 observability full
changes Nothing: it only prints.
help Grafana (OBSERVABILITY=full) listens on the server's port 3000,
help open only to the server itself. This prints the ssh command that
help brings that port to your computer, the address to open and where
help the admin password is. Run the command on your computer, in the
help repo folder; Ctrl+C there closes the tunnel.
id srv_grafana_pass
in s_logs
label Grafana password back to the file
note when the printed password no longer logs in
tags grafana password admin reset login forgot wrong 401 observability full
danger Grafana's admin password becomes the one in data/grafana-secret/admin_pass again.
runs grafana cli admin reset-admin-password --password-from-stdin
changes Grafana's admin password (to the file's).
help Grafana reads data/grafana-secret/admin_pass only on its first
help start. A password changed in Grafana afterwards, or a new file,
help leaves the two different, and the password the Grafana row points
help to fails. This sets Grafana's admin password to the file's.
help Only with OBSERVABILITY=full.
EOF
)

declare -A IN LABEL NOTE TAGS DANGER RUNS CHANGES HELP FAILS
ORDER=()
while IFS= read -r line; do
	key=${line%% *}; val=${line#* }
	[ "$key" = "$line" ] && val=""
	val=${val//DOMAIN/$D}; val=${val//MUC/$MUC}
	case $key in
	id) id=$val; ORDER+=("$id") ;;
	in) IN[$id]=$val ;;
	label) LABEL[$id]=$val ;;
	note) NOTE[$id]=$val ;;
	tags) TAGS[$id]=$val ;;
	danger) DANGER[$id]=$val ;;
	runs) RUNS[$id]+="${RUNS[$id]:+$'\n'}$val" ;;
	changes) CHANGES[$id]+="${CHANGES[$id]:+ }$val" ;;
	help) case $val:${HELP[$id]##*$'\n'} in
		'  '*|*:'  '*|*:) HELP[$id]+="${HELP[$id]:+$'\n'}$val" ;;
		*) HELP[$id]+=" $val" ;;
		esac ;;
	fails) FAILS[$id]+="${FAILS[$id]:+ }$val" ;;
	esac
done <<<"$ROWDATA"

WZ_ENV=.env
WZ_GUIDE=docs/guide
WZ_SECRETS=$WZ_GUIDE/00-secrets.md
WZ_UID=$(id -u)
WZ_GID=$(id -g)
WZ_NAMES=("" "Oracle account and API key" "Domain" "SSH password" "Admin email"
	"Oracle server setup" "Signup page with a gate" "Own server or home box" "Bridges" "Features" "Countries" "Observability" "Retention" "Welcome message")
WZ_ALL_PROFILES=(calls web social tor i2p bridges)
WZ_ALL_BRIDGES=(signal whatsapp telegram discord matrix mattermost steam irc matterbridge)
declare -A WZ_CHECKED=() WZ_BADCHECK=() WZ_ROW_NUM=(
	[setup_oracle]=1 [setup_domain]=2 [setup_ssh]=3 [setup_email]=4 [setup_server]=5
	[setup_signup]=6 [setup_ownserver]=7 [setup_bridges]=8 [setup_features]=9
	[setup_countries]=10 [setup_observability]=11 [setup_retention]=12 [setup_welcome]=13
)
WZ_IMG=
WZ_DEB_DIR=https://cloud.debian.org/images/cloud/trixie/20261116-2664
WZ_DEB_IMG=debian-13-genericcloud-arm64-20261116-2664.qcow2
WZ_DEB_SHA512=ecbb14df864d2f8842539733c10d7251c58294f86b85a487b23b2c959a9b75f003df6b289deb20e1aee03ef65de2b1429818689e1fbc4b727d579c61b247fee9

wz_ask() {
	local _a
	printf '%s' "$1"
	if [ "${3:-}" = hidden ]; then IFS= read -r -s _a || { echo; return 1; }; echo
	else IFS= read -r _a || { echo; return 1; }; fi
	printf -v "$2" '%s' "$_a"
}
wz_yes_no() { local a; wz_ask "$1 [y/N] " a || return 1; [ "$a" = y ] || [ "$a" = Y ]; }
wz_say_no() { printf '%s%s%s\n' "$RED" "$*" "$R"; }

wz_getenv() { [ -f "$WZ_ENV" ] && sed -n "s/^$1=//p" "$WZ_ENV" | tail -n 1 | sed "s/^'\(.*\)'$/\1/" || true; }
wz_hasenv() { [ -f "$WZ_ENV" ] && grep -q "^$1=" "$WZ_ENV"; }
wz_is_secret() { case $1 in SSH_PASSWORD|SSH_PASSWORD_HASH|SMTP_PASSWORD|TURNSTILE_SECRET) return 0;; esac; return 1; }
wz_line_for() { case $2 in *[\$#]*|\"*) printf "%s='%s'" "$1" "$2";; *) printf '%s=%s' "$1" "$2";; esac; }

wz_save() {
	local kv k v
	echo "Save to $WZ_ENV:"
	for kv in "$@"; do
		case $kv in
			-*) echo "  remove ${kv#-}" ;;
			*) k=${kv%%=*}; v=${kv#*=}
				if wz_is_secret "$k"; then echo "  $k=(hidden, ${#v} characters)"; else echo "  $k=$v"; fi ;;
		esac
	done
	wz_yes_no "Save?" || { echo "Not saved."; return 1; }
	wz_write_env "$@" && echo "Saved."
}

wz_write_env() {
	local kv k line key order=() seen=" "
	declare -A new=() del=()
	for kv in "$@"; do
		case $kv in
			-*) del[${kv#-}]=1 ;;
			*) k=${kv%%=*}; new[$k]=$(wz_line_for "$k" "${kv#*=}"); order+=("$k") ;;
		esac
	done
	(
		umask 077
		if [ -f "$WZ_ENV" ]; then
			while IFS= read -r line || [ -n "$line" ]; do
				key=${line%%=*}
				if [[ $line != *=* || -z $key ]]; then printf '%s\n' "$line"; continue; fi
				if [[ -n ${del[$key]+x} ]]; then continue; fi
				if [[ -n ${new[$key]+x} ]]; then
					[[ $seen == *" $key "* ]] || printf '%s\n' "${new[$key]}"
					seen+="$key "; continue
				fi
				printf '%s\n' "$line"
			done < "$WZ_ENV"
		fi
		for k in "${order[@]}"; do [[ $seen == *" $k "* ]] || { printf '%s\n' "${new[$k]}"; seen+="$k "; }; done
	) > "$WZ_ENV.new" && chmod 600 "$WZ_ENV.new" && mv "$WZ_ENV.new" "$WZ_ENV"
}

wz_c_plain() {
	[ -n "$1" ] || { echo "empty"; return 1; }
	[[ $1 != *[[:space:]]* ]] || { echo "has a space"; return 1; }
	[[ $1 != *\'* ]] || { echo "has a ' (single quote)"; return 1; }
	[[ $1 != *\\ ]] || { echo 'ends with a \ (backslash)'; return 1; }
}
wz_is_ipv4() {
	[[ $1 =~ ^([0-9]{1,3})\.([0-9]{1,3})\.([0-9]{1,3})\.([0-9]{1,3})$ ]] || return 1
	local o; for o in "${BASH_REMATCH[@]:1}"; do ((10#$o <= 255)) || return 1; done
}
wz_is_domain() { [[ $1 =~ ^([a-z0-9]([a-z0-9-]*[a-z0-9])?\.)+[a-z]{2,}$ ]]; }
wz_c_domain() {
	wz_c_plain "$1" || return 1
	wz_is_domain "$1" || wz_is_ipv4 "$1" || { echo "not a domain name (lowercase, like chat.example.com) or an IPv4 address"; return 1; }
}
wz_c_ipv4() { wz_c_plain "$1" || return 1; wz_is_ipv4 "$1" || { echo "not an IPv4 address (like 203.0.113.10)"; return 1; }; }
wz_c_email() {
	wz_c_plain "$1" || return 1
	[[ $1 =~ ^[^@]+@[^@]+\.[^@]+$ ]] || { echo "not an email address (like you@example.com)"; return 1; }
}
wz_c_host() {
	wz_c_plain "$1" || return 1
	[[ $1 =~ ^([A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?\.)+[A-Za-z]{2,}$ ]] || { echo "not a host name (like smtp.forwardemail.net)"; return 1; }
}
wz_c_port() {
	wz_c_plain "$1" || return 1
	[[ $1 =~ ^[0-9]{1,5}$ ]] && ((10#$1 >= 1 && 10#$1 <= 65535)) || { echo "not a port number (1 to 65535)"; return 1; }
}
wz_c_userhost() {
	local h
	wz_c_plain "$1" || return 1
	[[ $1 =~ ^[a-z_][a-z0-9_-]*@(.+)$ ]] && h=${BASH_REMATCH[1]} && { wz_is_domain "$h" || wz_is_ipv4 "$h"; } ||
		{ echo "not user@address (like you@203.0.113.7)"; return 1; }
}
wz_c_ssh_password() {
	wz_c_plain "$1" || return 1
	[ ${#1} -ge 16 ] || { echo "too short: ${#1} characters, needs 16"; return 1; }
}
wz_c_countries() { [[ $1 =~ ^[A-Z]{2}(,[A-Z]{2})*$ ]] || { echo "not two-letter codes like US,CA"; return 1; }; }
wz_c_retention() { # the same rule as make doctor
	local n=${1%?}
	[ "$1" = never ] && return 0
	[[ $1 =~ ^[1-9][0-9]{0,4}[dwy]$ ]] && case $1 in *d) [ "$n" -le 36500 ];; *w) [ "$n" -le 5214 ];; *y) [ "$n" -le 100 ];; esac && return 0
	echo "not <n>d, <n>w or <n>y from 1d to 100y, or never"; return 1
}
wz_c_welcome() { # a ' inside the single quotes that $ and # need breaks docker compose's .env
	case $1 in *\'*) case $1 in *[\$#]*) echo "a ' does not go with \$ or #: use ’ instead"; return 1;; esac;; esac
}
wz_c_signup_off() { case $1 in closed|invite|open) return 0;; esac; echo "closed, invite or open"; return 1; }

wz_oci_cfg() { local c; c=$(wz_getenv OCI_CONFIG); echo "${c:-$HOME/.oci/config}"; }
wz_oci_field() { awk -F= -v k="$1" '/^\[/{s=($0=="[DEFAULT]")} s && $1==k {sub(/^[^=]*=/,""); print; exit}' "$2"; }
wz_c_tenancy() { [[ $1 =~ ^ocid1\.tenancy\.oc1\..[a-z0-9]+$ ]] || { echo "tenancy= is not a tenancy OCID"; return 1; }; }
wz_c_user() { [[ $1 =~ ^ocid1\.user\.oc1\..[a-z0-9]+$ ]] || { echo "user= is not a user OCID"; return 1; }; }
wz_c_fingerprint() { [[ $1 =~ ^([0-9a-f]{2}:){15}[0-9a-f]{2}$ ]] || { echo "fingerprint= is not 16 pairs like 12:ab:..."; return 1; }; }
wz_c_region() { [[ $1 =~ ^[a-z]+-[a-z]+-[0-9]+$ ]] || { echo "region= is not a region like us-chicago-1"; return 1; }; }
wz_c_keyfile() {
	[ -f "$1" ] || { echo "key file $1 is missing"; return 1; }
	case $1 in "$HOME/.oci/"*) ;; *) echo "key file must be inside $HOME/.oci"; return 1;; esac
	head -n 1 "$1" | grep -qE '^-----BEGIN (RSA )?PRIVATE KEY-----$' || { echo "$1 is not a private key file"; return 1; }
}
wz_oci_ok() {
	local cfg=$1
	WZ_OCI_WHY=
	[ -f "$cfg" ] || { WZ_OCI_WHY="no $cfg"; return 1; }
	WZ_TEN=$(wz_oci_field tenancy "$cfg"); WZ_USR=$(wz_oci_field user "$cfg"); WZ_FP=$(wz_oci_field fingerprint "$cfg")
	WZ_REG=$(wz_oci_field region "$cfg"); WZ_KEY=$(wz_oci_field key_file "$cfg"); WZ_KEY=${WZ_KEY/#\~/$HOME}
	WZ_OCI_WHY=$(wz_c_tenancy "$WZ_TEN" && wz_c_user "$WZ_USR" && wz_c_fingerprint "$WZ_FP" && wz_c_region "$WZ_REG" && wz_c_keyfile "$WZ_KEY")
}

wz_profiles() { if wz_hasenv PROFILES; then wz_getenv PROFILES; else echo calls,web,social; fi; }
wz_in_list() { [[ ",$2," == *",$1,"* ]]; }
wz_own_server() { [ -n "$(wz_getenv SERVER_SSH)" ]; } # as make: an empty line is Oracle
wz_server_made() { [ -f deploy/terraform.tfstate ] && grep -q '"type": "oci_core_instance"' deploy/terraform.tfstate; }
wz_is_hash() { [[ $1 =~ ^\$6\$[^\$]+\$[./A-Za-z0-9]+$ ]]; }

wz_state() {
	local n=$1 r v cfg missing k cst cval
	WZ_ST=todo WZ_VAL=
	case $n in
	1) if wz_own_server; then WZ_ST=na WZ_VAL="not needed (own server)"; return; fi
		cfg=$(wz_oci_cfg)
		if [ ! -f "$cfg" ]; then WZ_ST=todo
		elif wz_oci_ok "$cfg"; then WZ_ST="done" WZ_VAL=$WZ_REG
		else WZ_ST=bad WZ_VAL=$WZ_OCI_WHY; fi ;;
	2) v=$(wz_getenv DOMAIN)
		if [ -z "$v" ]; then
			if [ -n "$(wz_getenv SERVER_IP)" ]; then WZ_VAL="A record to $(wz_getenv SERVER_IP)"
			elif wz_own_server; then WZ_VAL="A record to SERVER_IP (row 7)"
			else WZ_VAL="A record after row 5"; fi
		elif r=$(wz_c_domain "$v"); then WZ_ST="done" WZ_VAL=$v
		else WZ_ST=bad WZ_VAL=$r; fi ;;
	3) if wz_own_server; then WZ_ST=na WZ_VAL="not needed (own server)"; return; fi
		v=$(wz_getenv SSH_PASSWORD_HASH)
		if [ -z "$v" ]; then WZ_ST=todo
		elif wz_is_hash "$v"; then WZ_ST="done" WZ_VAL=set
		else WZ_ST=bad WZ_VAL="SSH_PASSWORD_HASH is not a SHA-512 hash"; fi ;;
	4) v=$(wz_getenv ADMIN_EMAIL)
		if [ -z "$v" ]; then WZ_ST=todo
		elif r=$(wz_c_email "$v"); then WZ_ST="done" WZ_VAL=$v
		else WZ_ST=bad WZ_VAL=$r; fi ;;
	5) if wz_own_server; then WZ_ST=na WZ_VAL="not needed (own server)"; return; fi
		v=$(wz_getenv SERVER_IP)
		if wz_server_made; then
			if [ -z "$v" ]; then WZ_ST=todo WZ_VAL="made; SERVER_IP not saved yet"
			elif r=$(wz_c_ipv4 "$v"); then WZ_ST="done" WZ_VAL=$v
			else WZ_ST=bad WZ_VAL="SERVER_IP $r"; fi
		else
			missing=
			wz_oci_ok "$(wz_oci_cfg)" || missing=1
			wz_is_hash "$(wz_getenv SSH_PASSWORD_HASH)" || missing+=${missing:+ and }3
			case $missing in
				'') WZ_VAL="not made yet" ;;
				*and*) WZ_VAL="needs rows $missing" ;;
				*) WZ_VAL="needs row $missing" ;;
			esac
		fi ;;
	6) v=$(wz_getenv SIGNUP)
		case ${v:-open} in
			open|invite|closed) WZ_ST=off WZ_VAL=off ;;
			gated)
				missing=
				for k in SMTP_HOST SMTP_PORT SMTP_USERNAME SMTP_PASSWORD TURNSTILE_SITEKEY TURNSTILE_SECRET; do
					[ -n "$(wz_getenv $k)" ] || missing+=" $k"
				done
				if [ -n "$missing" ]; then WZ_ST=todo WZ_VAL="needs${missing}"
				elif ! r=$(wz_c_host "$(wz_getenv SMTP_HOST)"); then WZ_ST=bad WZ_VAL="SMTP_HOST $r"
				elif ! r=$(wz_c_port "$(wz_getenv SMTP_PORT)"); then WZ_ST=bad WZ_VAL="SMTP_PORT $r"
				elif ! r=$(wz_c_email "$(wz_getenv SMTP_USERNAME)"); then WZ_ST=bad WZ_VAL="SMTP_USERNAME $r"
				else WZ_ST="done" WZ_VAL=$(wz_getenv SMTP_HOST); fi ;;
			*) WZ_ST=bad WZ_VAL="SIGNUP=$v is not open, invite, closed or gated" ;;
		esac ;;
	7) if ! wz_own_server; then WZ_ST=off WZ_VAL=off; return; fi
		v=$(wz_getenv SERVER_SSH)
		if ! r=$(wz_c_userhost "$v"); then WZ_ST=bad WZ_VAL="SERVER_SSH $r"
		elif [ -z "$(wz_getenv SERVER_IP)" ]; then WZ_ST=todo WZ_VAL="needs SERVER_IP"
		elif ! r=$(wz_c_ipv4 "$(wz_getenv SERVER_IP)"); then WZ_ST=bad WZ_VAL="SERVER_IP $r"
		elif [ -n "$(wz_getenv RELAY)" ] && ! r=$(wz_c_userhost "$(wz_getenv RELAY)"); then WZ_ST=bad WZ_VAL="RELAY $r"
		else WZ_ST="done" WZ_VAL=$v; [ -z "$(wz_getenv RELAY)" ] || WZ_VAL+=", relay $(wz_getenv RELAY)"; fi ;;
	8) if ! wz_in_list bridges "$(wz_profiles)"; then WZ_ST=off WZ_VAL=off; return; fi
		v=$(wz_getenv BRIDGES)
		if [ -z "$v" ]; then WZ_ST=todo WZ_VAL="pick the networks"; return; fi
		for k in ${v//,/ }; do
			wz_in_list "$k" "$(IFS=,; echo "${WZ_ALL_BRIDGES[*]}")" || { WZ_ST=bad WZ_VAL="BRIDGES has $k, not a network here"; return; }
		done
		WZ_ST="done" WZ_VAL=${v//,/, } ;;
	9) v=$(wz_profiles)
		for k in ${v//,/ }; do
			wz_in_list "$k" "$(IFS=,; echo "${WZ_ALL_PROFILES[*]}")" || { WZ_ST=bad WZ_VAL="PROFILES has $k, not a feature here"; return; }
		done
		WZ_ST="done"
		if ! wz_hasenv PROFILES; then WZ_VAL="calls, web, social (default)"
		elif [ -z "$v" ]; then WZ_VAL=none
		else WZ_VAL=${v//,/, }; fi ;;
	10) v=$(wz_getenv GEO_COUNTRIES)
		if [ -z "$v" ]; then WZ_ST=off WZ_VAL=off; return; fi
		if ! r=$(wz_c_countries "$v"); then WZ_ST=bad WZ_VAL="GEO_COUNTRIES $r"; return; fi
		case $(wz_getenv BLOCKLIST) in
			''|on) WZ_ST="done" WZ_VAL="${v//,/, }, blocklist on" ;;
			off) WZ_ST="done" WZ_VAL="${v//,/, }, blocklist off" ;;
			*) WZ_ST=bad WZ_VAL="BLOCKLIST=$(wz_getenv BLOCKLIST) is not on or off" ;;
		esac ;;
	11) v=$(sed -n "s/^OBSERVABILITY=//p" "$WZ_ENV" 2>/dev/null | tail -n 1) # raw, as make doctor reads it
		case $v in
			''|off) WZ_ST=off WZ_VAL=off ;;
			slim|full) WZ_ST="done" WZ_VAL=$v ;;
			*) WZ_ST=bad WZ_VAL="OBSERVABILITY=$v is not off, slim or full" ;;
		esac ;;
	12) v=$(sed -n "s/^RETENTION=//p" "$WZ_ENV" 2>/dev/null | tail -n 1) # raw, as make doctor reads it
		if [ -z "$v" ]; then WZ_ST="done" WZ_VAL="2w (default)"
		elif ! r=$(wz_c_retention "$v"); then WZ_ST=bad WZ_VAL="RETENTION=$v $r"
		elif [ "$v" = never ] && [ "$(wz_getenv OBSERVABILITY)" = full ]; then WZ_ST=bad WZ_VAL="never with OBSERVABILITY=full (row 11)"
		else WZ_ST="done" WZ_VAL=$v; fi ;;
	13) v=$(wz_getenv WELCOME_MESSAGE)
		r=$(sed -n "s/^WELCOME_MESSAGE=//p" "$WZ_ENV" 2>/dev/null | tail -n 1) # raw, as docker compose reads it
		if [ -z "$v" ]; then WZ_ST=off WZ_VAL=off
		elif [[ $r != \'* && $r == *[\$#]* ]]; then WZ_ST=bad WZ_VAL="WELCOME_MESSAGE: \$ or # outside single quotes, docker compose empties \$username and cuts at #; e enters it again"
		elif ! r=$(wz_c_welcome "$v"); then WZ_ST=bad WZ_VAL="WELCOME_MESSAGE: $r"
		else WZ_ST="done" WZ_VAL=$v; fi ;;
	esac
	if [ -n "${WZ_STATUS:-}" ] && [ -f "$WZ_STATUS/$n" ]; then
		{ IFS= read -r cst; IFS= read -r cval; } < "$WZ_STATUS/$n"
		if [ "$cst" = bad ]; then WZ_ST=bad WZ_VAL=$cval
		elif [ "$cst" = ok ] && [ "$WZ_ST" = "done" ]; then WZ_VAL+=", $cval"; fi
	elif [ -n "${WZ_BADCHECK[$n]:-}" ]; then WZ_ST=bad WZ_VAL=${WZ_BADCHECK[$n]}
	elif [ -n "${WZ_CHECKED[$n]:-}" ] && [ "$WZ_ST" = "done" ]; then WZ_VAL+=", ${WZ_CHECKED[$n]}"; fi
}

wz_progress() {
	local n done=0 need=0 own=0
	wz_own_server && own=1
	for n in 1 2 3 4 5 7; do
		[ "$n" != 7 ] || [ "$own" = 1 ] || continue
		wz_state "$n"
		[ "$WZ_ST" = na ] && continue
		need=$((need + 1)); [ "$WZ_ST" = "done" ] && done=$((done + 1))
	done
	printf '%s of %s required done' "$done" "$need"
}
wz_row_state() { local n=${WZ_ROW_NUM[$1]:-}; if [ -n "$n" ]; then wz_state "$n"; else WZ_ST=todo WZ_VAL=; fi; }
row_note_load() {
	case $1 in
		s_setup|setup_next) ROW_NOTE=$(wz_progress); ROW_NOTE_COLOR=$DIM ;;
		setup_*)
			wz_row_state "$1"
			case $WZ_ST in
				done) ROW_NOTE="✓ $WZ_VAL"; ROW_NOTE_COLOR=$DIM ;;
				bad) ROW_NOTE="! $WZ_VAL"; ROW_NOTE_COLOR=$RED ;;
				na|off) ROW_NOTE=$WZ_VAL; ROW_NOTE_COLOR=$DIM ;;
				*) ROW_NOTE=$WZ_VAL; ROW_NOTE_COLOR=$B ;;
			esac ;;
		*) ROW_NOTE=${NOTE[$1]:-}; ROW_NOTE_COLOR=$DIM ;;
	esac
}
row_note() { row_note_load "$1"; printf '%s' "$ROW_NOTE"; }

wz_info() {
	case $1 in
	1) cat <<'EOF'
Oracle's free server needs an Oracle Cloud account (a card check at
sign-up) and an API key, so row 5 can make the server. The key
is a file in ~/.oci with ~/.oci/config beside it; .env gets a copy of
the config's values (OCI_*).
EOF
	;;
	2) cat <<'EOF'
Your chat addresses end in it (you@chat.example.com). At your DNS
company, its A record points at the server's IP, which row 5 saves as
SERVER_IP. No domain: the server's IP address instead (and, with no
PROFILES line, PROFILES=calls,web). Saved in .env as DOMAIN.
EOF
	;;
	3) cat <<'EOF'
Password of the user debian on the Oracle server, set when the server
is made. Type one (16 or more characters) or let the wizard make one.
.env keeps its hash (SSH_PASSWORD_HASH); one it makes is kept too
(SSH_PASSWORD), so you can read it later.
EOF
	;;
	4) cat <<'EOF'
Any address you read. Let's Encrypt uses it for your certificates, and
your server shows it to other servers and apps as its contact. Saved in
.env as ADMIN_EMAIL.
EOF
	;;
	5) cat <<'EOF'
Makes the Oracle A1 server with OpenTofu: a bucket with the Debian 13
image, a network and one server (2 OCPU, 12 GB RAM, 100 GB disk). Needs
rows 1 and 3. Asks before each part; Oracle is often full, so it keeps
trying until there is room. Saved in .env as SERVER_IP and OCI_AD_INDEX.
EOF
	;;
	6) cat <<'EOF'
A signup page on join.DOMAIN: a person confirms their email and
passes a Cloudflare Turnstile check, then gets an account. Needs an
email account that can send (SMTP) and Turnstile keys. Off means SIGNUP
is closed, invite or open. Saved in .env (SIGNUP, SMTP_*, TURNSTILE_*).
EOF
	;;
	7) cat <<'EOF'
Your own server or a box at home instead of Oracle. SERVER_SSH is the
login the deploy uses (user@address), SERVER_IP the address people
connect to. A home box behind CGNAT also needs a relay VPS (RELAY).
With this on, rows 1, 3 and 5 are not needed.
EOF
	;;
	8) cat <<'EOF'
Reach people on Signal, WhatsApp, Telegram and other networks from
your XMPP account. Pick the networks here; each person signs in from
their own chat app later. Saved in .env as BRIDGES, with bridges added
to PROFILES.
EOF
	;;
	9) cat <<'EOF'
Parts of the server you switch on or off: calls, web (port 443 and
chat in a browser), social (blogs and Movim), tor, i2p, bridges. No
PROFILES line means calls, web and social. Saved in .env as PROFILES.
EOF
	;;
	10) cat <<'EOF'
Only people and servers in the countries you list can connect, on
every chat port and 443; SSH stays open. A threat blocklist drops known
attackers inside those countries. Tor and I2P are not filtered. People
abroad or on a VPN exit elsewhere are blocked, and so are servers
abroad. Saved in .env as GEO_COUNTRIES and BLOCKLIST (off, or no line
for on).
EOF
	;;
	11) cat <<'EOF'
Which logs the server writes. off: the lines this stack always wrote
(Prosody errors, the bot check on the front page, coturn). slim adds
web and port-443 access logs (IP address, page, browser), Prosody at
info and failed chat logins with their IP. full adds Grafana
dashboards over an SSH tunnel: those logs with country and network,
every host log line (sshd, sudo), Prosody metrics. All kept for
RETENTION (full: not never). Saved in .env as OBSERVABILITY (no line
for off). Apply with make deploy from your computer, not make up on
the server: the geo timer and the front page follow only make deploy.
EOF
	;;
	12) cat <<'EOF'
How long the server keeps uploaded files, message history, group chat
history and logs: one period for all. <n>d, <n>w or <n>y from 1d to
100y (2w, 30d, 1y), or never: nothing expires, and an account its
owner deletes is only disabled. never does not go with
OBSERVABILITY=full. No RETENTION line means 2w. make deploy applies it.
EOF
	;;
	13) cat <<'EOF'
One chat message from the server (your domain) to each new account,
once, right after signup: links to your voice server, rules, where to
ask for help. $username becomes the new account's name, $host your
domain. Sent for invite links, the signup page and signups in an app;
not for accounts made with prosodyctl adduser (Accounts, Add), and not
to accounts that already exist. One line. Saved in .env as
WELCOME_MESSAGE (no line for off); - at the prompt removes it.
make deploy applies it.
EOF
	;;
	esac
}

wz_guide_parts() {
	case $1 in
	1) printf '%s\n' "$WZ_SECRETS|### Oracle Cloud account" "$WZ_SECRETS|### Oracle API key" "$WZ_GUIDE/05-oci-api-key.md" ;;
	2) printf '%s\n' "$WZ_SECRETS|### Domain and DNS" "$WZ_GUIDE/03-domain.md" ;;
	3) printf '%s\n' "$WZ_SECRETS|### SSH password and SSH key" ;;
	4) printf '%s\n' "$WZ_SECRETS|### Admin email" ;;
	5) printf '%s\n' "$WZ_GUIDE/06-create-server.md" ;;
	6) printf '%s\n' "$WZ_SECRETS|### Email for the signup page (\`SIGNUP=gated\`)" "$WZ_SECRETS|### Turnstile keys (\`SIGNUP=gated\`)" \
		"$WZ_GUIDE/11-invites.md|## Email account for a gated signup" ;;
	7) printf '%s\n' "$WZ_SECRETS|### Own server, home box, relay" "$WZ_GUIDE/19-home.md" ;;
	8) printf '%s\n' "$WZ_SECRETS|### Bridges" "$WZ_GUIDE/21-bridges.md" ;;
	9) printf '%s\n' "$WZ_GUIDE/12-calls.md|## Turn calls off" ;;
	10) printf '%s\n' "$WZ_GUIDE/07-deploy.md|## Who can connect" ;;
	11) printf '%s\n' "$WZ_GUIDE/07-deploy.md|## Logs" ;;
	12) printf '%s\n' "$WZ_GUIDE/16-logs.md|## How long lines are kept: \`RETENTION\`" ;;
	13) printf '%s\n' "$WZ_GUIDE/11-invites.md|## Welcome message for new accounts" ;;
	esac
}
wz_section() { # FILE HEADING: from the heading to the next one as high
	awk -v h="$2" '
		/^ *(```|~~~)/ { fence = !fence }
		!on && $0 == h { on = 1; lvl = index($0, " "); print; next }
		on && !fence && /^#+ / && index($0, " ") <= lvl { exit }
		on { print }
		END { if (!on) print "(guide section not found: " h ")" }' "$1"
}
wz_page() { awk 'NR == 1 && $0 == "---" { fm = 1; next } fm && $0 == "---" { fm = 0; next } !fm' "$1"; }
wz_more() {
	local p
	{
		while IFS= read -r p; do
			echo "== ${p%%|*}"
			if [[ $p == *"|"* ]]; then wz_section "${p%%|*}" "${p#*|}"; else wz_page "$p"; fi
			echo
		done < <(wz_guide_parts "$1")
	} | sed -E "s/\*\*([^*]+)\*\*/$B\1$R/g; s/\[([^]]+)\]\([^)]+\)/\1/g; s/<(https?:[^>]+)>/\1/g" |
		if [ -t 1 ] && command -v less >/dev/null; then less -R; else cat; fi
}

wz_field() {
	local key=$1 label=$2 check=$3 cur hint v r
	cur=$(wz_getenv "$key")
	if [ -z "$cur" ]; then hint="not set"; elif wz_is_secret "$key"; then hint="set, ${#cur} characters"; else hint=$cur; fi
	while :; do
		wz_ask "$label [$hint; Enter keeps it]: " v "${4:-}" || { FV=; return 0; }
		[ -n "$v" ] || { FV=; return 0; }
		if r=$($check "$v"); then FV=$v; return 0; fi
		wz_say_no "$r. Again, or Enter to keep it."
	done
}
wz_done_row() {
	unset "WZ_CHECKED[$1]" "WZ_BADCHECK[$1]"
	[ -z "${WZ_STATUS:-}" ] || rm -f "$WZ_STATUS/$1"
}
wz_status_save() { # N: this session's check result, for the next list
	local n=$1 f
	[ -n "${WZ_STATUS:-}" ] || return 0
	f=$WZ_STATUS/$n
	if [ -n "${WZ_BADCHECK[$n]:-}" ]; then printf 'bad\n%s\n' "${WZ_BADCHECK[$n]}" > "$f"
	elif [ -n "${WZ_CHECKED[$n]:-}" ]; then printf 'ok\n%s\n' "${WZ_CHECKED[$n]}" > "$f"
	else rm -f "$f"; fi
}

wz_enter() {
	local n=$1 a pairs=()
	case $n in
	1) wz_enter_oracle ;;
	2) wz_field DOMAIN "Domain, or the server's IP address" wz_c_domain
		[ -n "$FV" ] || return
		pairs=("DOMAIN=$FV")
		if wz_is_ipv4 "$FV" && ! wz_hasenv PROFILES; then
			echo "No domain: blogs and Movim need a name, so PROFILES=calls,web (row 9 changes it)."
			pairs+=("PROFILES=calls,web")
		fi
		if wz_save "${pairs[@]}"; then
			wz_done_row 2
			[ "$FV" = "$D" ] || echo "Back to the menu to use $FV (it starts the menu again)."
		fi ;;
	3) wz_enter_ssh_password ;;
	4) wz_field ADMIN_EMAIL "Admin email" wz_c_email
		[ -n "$FV" ] && wz_save "ADMIN_EMAIL=$FV" ;;
	5) wz_enter_server ;;
	6) if [ "$(wz_getenv SIGNUP)" != gated ]; then
			wz_yes_no "Turn the signup page on (SIGNUP=gated), then enter its values?" || return
			pairs+=(SIGNUP=gated)
		else
			wz_ask "c change its values, o turn it off, Enter back: " a || return
			if [ "$a" = o ]; then
				wz_field SIGNUP "Without the page: closed (no new accounts), invite (invite links only), open (anyone, from a chat app)" wz_c_signup_off
				[ -n "$FV" ] && wz_save "SIGNUP=$FV" && wz_done_row 6
				return
			fi
			[ "$a" = c ] || return
		fi
		wz_field SMTP_HOST "SMTP server (like smtp.forwardemail.net)" wz_c_host; [ -n "$FV" ] && pairs+=("SMTP_HOST=$FV")
		wz_field SMTP_PORT "SMTP port, SSL from the first byte (465)" wz_c_port; [ -n "$FV" ] && pairs+=("SMTP_PORT=$FV")
		[ -z "$FV" ] && [ -z "$(wz_getenv SMTP_PORT)" ] && pairs+=(SMTP_PORT=465)
		wz_field SMTP_USERNAME "SMTP user name (an email address)" wz_c_email; [ -n "$FV" ] && pairs+=("SMTP_USERNAME=$FV")
		wz_field SMTP_PASSWORD "SMTP password (hidden)" wz_c_plain hidden; [ -n "$FV" ] && pairs+=("SMTP_PASSWORD=$FV")
		wz_field TURNSTILE_SITEKEY "Turnstile site key" wz_c_plain; [ -n "$FV" ] && pairs+=("TURNSTILE_SITEKEY=$FV")
		wz_field TURNSTILE_SECRET "Turnstile secret key (hidden)" wz_c_plain hidden; [ -n "$FV" ] && pairs+=("TURNSTILE_SECRET=$FV")
		[ ${#pairs[@]} -gt 0 ] && wz_save "${pairs[@]}" && wz_done_row 6 ;;
	7) if ! wz_own_server; then
			wz_yes_no "Use your own server or home box instead of Oracle?" || return
		else
			wz_ask "c change its values, o turn it off (back to Oracle), Enter back: " a || return
			if [ "$a" = o ]; then wz_save -SERVER_SSH -RELAY && wz_done_row 7; return; fi
			[ "$a" = c ] || return
		fi
		wz_field SERVER_SSH "Login the deploy uses, user@address" wz_c_userhost; [ -n "$FV" ] && pairs+=("SERVER_SSH=$FV")
		wz_field SERVER_IP "Address people connect to (with a relay: the relay's)" wz_c_ipv4; [ -n "$FV" ] && pairs+=("SERVER_IP=$FV")
		wz_field RELAY "Relay VPS, user@address (only behind CGNAT)" wz_c_userhost; [ -n "$FV" ] && pairs+=("RELAY=$FV")
		if [ ${#pairs[@]} -gt 0 ]; then wz_save "${pairs[@]}" && wz_done_row 7 || return; fi
		wz_own_server && wz_own_key ;;
	8) wz_toggle BRIDGES "$(wz_getenv BRIDGES)" "${WZ_ALL_BRIDGES[@]}" ;;
	9) wz_toggle PROFILES "$(wz_profiles)" "${WZ_ALL_PROFILES[@]}" ;;
	10) if [ -z "$(wz_getenv GEO_COUNTRIES)" ]; then
			wz_yes_no "Turn the country filter on (GEO_COUNTRIES)?" || return
		else
			wz_ask "c change the countries, b blocklist on or off, o turn it off, Enter back: " a || return
			case $a in
				o) wz_save -GEO_COUNTRIES && wz_done_row 10; return ;;
				b) if [ "$(wz_getenv BLOCKLIST)" = off ]; then wz_save -BLOCKLIST; else wz_save BLOCKLIST=off; fi
					wz_done_row 10; return ;;
				c) ;;
				*) return ;;
			esac
		fi
		wz_field GEO_COUNTRIES "Two-letter country codes, comma-separated (like US,CA)" wz_c_countries
		[ -n "$FV" ] && wz_save "GEO_COUNTRIES=$FV" && wz_done_row 10 ;;
	11) case $(wz_getenv OBSERVABILITY) in
			slim) if [ "$(wz_getenv RETENTION)" = never ]; then
					wz_say_no "Stays slim: full needs a RETENTION period, and RETENTION=never (row 12)."
				else wz_save OBSERVABILITY=full && wz_done_row 11; fi ;;
			full) wz_save -OBSERVABILITY && wz_done_row 11 ;;
			*) wz_save OBSERVABILITY=slim && wz_done_row 11 ;;
		esac ;;
	12) wz_field RETENTION "Keep files, history and logs for (2w, 30d, 1y, never)" wz_c_retention
		[ -z "$FV" ] && return
		if [ "$FV" = never ] && [ "$(wz_getenv OBSERVABILITY)" = full ]; then
			wz_say_no "Not saved: never does not go with OBSERVABILITY=full (row 11)."; return
		fi
		wz_save "RETENTION=$FV" && wz_done_row 12 ;;
	13) wz_field WELCOME_MESSAGE "Welcome message, one line (- removes it)" wz_c_welcome
		[ -z "$FV" ] && return
		if [ "$FV" = - ]; then wz_save -WELCOME_MESSAGE && wz_done_row 13
		else wz_save "WELCOME_MESSAGE=$FV" && wz_done_row 13; fi ;;
	esac
}

wz_toggle() {
	local key=$1 cur=$2 a t i name new p pairs; shift 2
	local names=("$@")
	new=; for i in ${cur//,/ }; do
		if wz_in_list "$i" "$(IFS=,; echo "${names[*]}")"; then new+=",$i"
		else wz_say_no "$key has $i, not in the list: dropped when you save."; fi
	done; cur=${new#,}
	while :; do
		for i in "${!names[@]}"; do
			if wz_in_list "${names[$i]}" "$cur"; then printf '%s%2d ✓ %s%s\n' "$DIM" $((i + 1)) "${names[$i]}" "$R"
			else printf '%s%2d   %s%s\n' "$B" $((i + 1)) "${names[$i]}" "$R"; fi
		done
		wz_ask "Numbers or names to switch, with commas (like 1,3); s save; Enter back: " a || return
		case $a in
			"") return ;;
			s|S) break ;;
		esac
		for t in ${a//,/ }; do
			name=
			if [[ $t =~ ^[0-9]+$ ]] && [ "$t" -ge 1 ] && [ "$t" -le ${#names[@]} ]; then name=${names[$((t - 1))]}
			else for i in "${names[@]}"; do [ "$i" = "$t" ] && name=$t; done; fi
			[ -n "$name" ] || { wz_say_no "$t: not in the list."; continue; }
			new=
			if wz_in_list "$name" "$cur"; then
				for i in ${cur//,/ }; do [ "$i" = "$name" ] || new+=",$i"; done
			else new="$cur,$name"; fi
			cur=${new#,}
		done
	done
	pairs=("$key=$cur")
	if [ "$key" = BRIDGES ]; then
		p=$(wz_profiles)
		if [ -n "$cur" ] && ! wz_in_list bridges "$p"; then pairs+=("PROFILES=${p:+$p,}bridges")
		elif [ -z "$cur" ] && wz_in_list bridges "$p"; then
			new=; for i in ${p//,/ }; do [ "$i" = bridges ] || new+=",$i"; done; pairs+=("PROFILES=${new#,}")
		fi
	fi
	wz_save "${pairs[@]}" && wz_done_row 8 && wz_done_row 9
}

wz_enter_ssh_password() {
	local pw pw2 gen='' hash r
	if wz_server_made; then
		wz_say_no "OpenTofu made the Oracle server with the hash in .env. A new hash makes it plan"
		wz_say_no "to replace the server (a new, empty one), so make deploy stops. Not changed."
		return
	fi
	echo "Type a password (16 or more characters, no spaces or '), or press Enter to have one made."
	wz_ask "Password: " pw hidden || return
	if [ -z "$pw" ]; then
		gen=1
		pw=$(LC_ALL=C tr -dc 'A-Za-z0-9' </dev/urandom | head -c 24 || true)
		echo "Made a 24-character password; saving keeps it in .env as SSH_PASSWORD."
	else
		r=$(wz_c_ssh_password "$pw") || { wz_say_no "$r. Not saved."; return; }
		wz_ask "Again: " pw2 hidden || return
		[ "$pw" = "$pw2" ] || { wz_say_no "The two did not match. Not saved."; return; }
	fi
	hash=$(wz_make_hash "$pw") && [ -n "$hash" ] || return
	if [ -n "$gen" ]; then wz_save "SSH_PASSWORD_HASH=$hash" "SSH_PASSWORD=$pw"
	elif wz_hasenv SSH_PASSWORD; then wz_save "SSH_PASSWORD_HASH=$hash" -SSH_PASSWORD
	else wz_save "SSH_PASSWORD_HASH=$hash"; fi
}

wz_enter_oracle() {
	local cfg a src name dest lines=() l k v t u f g pairs
	cfg=$(wz_oci_cfg)
	if wz_oci_ok "$cfg"; then
		echo "$cfg is there and looks right (region $WZ_REG)."
		wz_ask "u copy its values into .env, n replace it with a new key, Enter back: " a || return
		case $a in
			u) wz_save "OCI_CONFIG=$cfg" "OCI_TENANCY=$WZ_TEN" "OCI_USER=$WZ_USR" "OCI_FINGERPRINT=$WZ_FP" "OCI_REGION=$WZ_REG" "OCI_KEY_FILE=$WZ_KEY"
				wz_done_row 1; return ;;
			n) ;;
			*) return ;;
		esac
	fi
	wz_ask "Path of the private key (.pem) you downloaded from Oracle: " src || return
	src=${src/#\~/$HOME}
	[ -f "$src" ] || { wz_say_no "No file $src. Not saved."; return; }
	head -n 1 "$src" | grep -qE '^-----BEGIN (RSA )?PRIVATE KEY-----$' || { wz_say_no "$src is not a private key file. Not saved."; return; }
	name=$(basename "$src"); dest=$HOME/.oci/$name
	if [ "$src" != "$dest" ]; then
		[ ! -e "$dest" ] || { wz_say_no "$dest exists already. Not moved."; return; }
		echo "Moves $src to $dest and sets mode 600 (only you can read it)."
		wz_yes_no "Move it?" || { echo "Not moved."; return; }
		mkdir -p "$HOME/.oci" && chmod 700 "$HOME/.oci" && mv "$src" "$dest" && chmod 600 "$dest" || { wz_say_no "Move failed."; return; }
		echo "Moved."
	fi
	echo "Paste Oracle's \"Configuration file preview\", then press Enter on an empty line:"
	while IFS= read -r l; do l=${l%$'\r'}; [ -n "$l" ] || break; lines+=("$l"); done
	t='' u='' f='' g=''
	for l in "${lines[@]}"; do
		k=${l%%=*}; v=${l#*=}
		case $k in tenancy) t=$v;; user) u=$v;; fingerprint) f=$v;; region) g=$v;; esac
	done
	v=$(wz_c_tenancy "$t" && wz_c_user "$u" && wz_c_fingerprint "$f" && wz_c_region "$g") || { wz_say_no "$v. Not saved."; return; }
	echo "Writes $cfg:"
	printf '  %s\n' "[DEFAULT]" "user=$u" "fingerprint=$f" "tenancy=$t" "region=$g" "key_file=$dest"
	if [ -e "$cfg" ]; then
		wz_ask "$cfg exists; type yes to replace it: " a || return
		[ "$a" = yes ] || { echo "Not written."; return; }
	else
		wz_yes_no "Write it?" || { echo "Not written."; return; }
	fi
	( umask 077; mkdir -p "$(dirname "$cfg")"
		printf '%s\n' "[DEFAULT]" "user=$u" "fingerprint=$f" "tenancy=$t" "region=$g" "key_file=$dest" > "$cfg" ) &&
		chmod 600 "$cfg" && echo "Written." || { wz_say_no "Could not write $cfg. Not saved."; return; }
	wz_save "OCI_CONFIG=$cfg" "OCI_TENANCY=$t" "OCI_USER=$u" "OCI_FINGERPRINT=$f" "OCI_REGION=$g" "OCI_KEY_FILE=$dest"
	wz_done_row 1
}

wz_dc() {
	if [ -f "$WZ_ENV" ]; then DEPLOY_UID=$WZ_UID DEPLOY_GID=$WZ_GID docker compose --progress quiet --env-file "$WZ_ENV" -f deploy/compose.yaml "$@"
	else DEPLOY_UID=$WZ_UID DEPLOY_GID=$WZ_GID docker compose --progress quiet -f deploy/compose.yaml "$@"; fi
}
wz_run() { wz_dc run --rm -T runner "$@" </dev/null; }
wz_need_docker() {
	docker compose version >/dev/null 2>&1 && return 0
	wz_say_no "Needs Docker with compose (guide chapter 4)."; return 1
}
wz_need_image() {
	wz_need_docker || return 1
	WZ_IMG=$(wz_dc config --images runner 2>/dev/null | head -n 1)
	[ -n "$WZ_IMG" ] || { wz_say_no "Could not read the image name from deploy/compose.yaml."; return 1; }
	docker image inspect "$WZ_IMG" >/dev/null 2>&1 && return 0
	echo "The deploy tools image $WZ_IMG is not built yet. Builds it from deploy/Dockerfile"
	echo "(docker compose build runner: downloads Debian packages and OpenTofu, a few minutes, once)."
	wz_yes_no "Build it?" || return 1
	wz_dc build -q runner
}

wz_ssh_up() {
	wz_run ssh -i .cache/ssh/id_ed25519 -o IdentitiesOnly=yes -o BatchMode=yes -o ConnectTimeout=5 \
		-o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=.cache/ssh/known_hosts \
		"debian@$1" 'echo "Debian $(cat /etc/debian_version) $(uname -m)"' 2>/dev/null
}
wz_wait_ssh() { # IP: up to 5 minutes
	local i out
	echo "Waiting for SSH on $1 (ssh as debian with the deploy key, in $WZ_IMG; up to 5 minutes)."
	for i in $(seq 1 60); do
		if out=$(wz_ssh_up "$1"); then echo "Server up: $out"; return 0; fi
		sleep 5
	done
	wz_say_no "No SSH after 5 minutes."; return 1
}
wz_tofu_ip() { # prints the server's IP from OpenTofu's state, or nothing
	wz_run tofu state list oci_core_instance.server 2>/dev/null | grep -q . || return 0
	wz_run tofu output -raw public_ip 2>/dev/null
}
wz_dns_records() { # the records of guide chapters 6 and 7, filled in; nothing without a domain
	local d ip w
	d=$(wz_getenv DOMAIN); ip=$(wz_getenv SERVER_IP)
	{ [ -n "$d" ] && ! wz_is_ipv4 "$d"; } || return 0
	ip=${ip:-<server address, row 5 or 7>}
	w=$((${#d} + 31))
	echo "DNS records for $d (guide chapters 6 and 7), at the company that runs its DNS:"
	printf '  %-4s %-*s %s\n' Type "$w" Name Value \
		A "$w" "$d" "$ip" \
		A "$w" "*.$d" "$ip" \
		SRV "$w" "_xmpps-client._tcp.$d" "priority 0, weight 5, port 443, target $d" \
		SRV "$w" "_xmpps-server._tcp.$d" "priority 0, weight 5, port 443, target $d" \
		SRV "$w" "_xmpp-client._tcp.$d" "priority 10, weight 5, port 5222, target $d" \
		SRV "$w" "_xmpp-server._tcp.$d" "priority 10, weight 5, port 5269, target $d" \
		SRV "$w" "_xmpps-server._tcp.conference.$d" "priority 0, weight 5, port 443, target $d"
	echo "  Most DNS panels add your registered domain to the name themselves: type"
	echo "  only the part before it (the registered domain itself: @). Cloudflare:"
	echo "  every record \"DNS only\" (grey cloud)."
}
wz_own_key() { # own server: make the deploy key if missing, put it on SERVER_SSH and RELAY
	local a tty=()
	wz_need_image || return
	if [ ! -f deploy/.cache/ssh/id_ed25519 ]; then
		echo "Makes the SSH key deploy/.cache/ssh/id_ed25519 (ssh-keygen in $WZ_IMG, no passphrase)."
		echo "make deploy logs in to your server with it."
		wz_yes_no "Make it?" || { echo "Not made."; return; }
		wz_run sh -c 'mkdir -p .cache/ssh && ssh-keygen -q -t ed25519 -N "" -C xmpp-megabox -f .cache/ssh/id_ed25519' ||
			{ wz_say_no "ssh-keygen failed."; return; }
		echo "Made."
	fi
	[ -t 0 ] && [ -t 1 ] && tty=(-t)
	for a in "$(wz_getenv SERVER_SSH)" $(wz_getenv RELAY); do
		echo "Puts the key's public half on $a (ssh-copy-id in $WZ_IMG). Asks for that"
		echo "login's password once. Skip it if the key is there already."
		wz_yes_no "Run it?" || continue
		docker run --rm -i "${tty[@]}" --user "$WZ_UID:$WZ_GID" -e HOME=/tmp -v "$PWD/deploy/.cache/ssh:/ssh" \
			--entrypoint sh "$WZ_IMG" -c 'mkdir -p "$HOME/.ssh" && exec ssh-copy-id "$@"' ssh-copy-id \
			-i /ssh/id_ed25519.pub -F /dev/null \
			-o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=/ssh/known_hosts "$a" ||
			wz_say_no "ssh-copy-id to $a failed (above). Check the login and password; guide chapter 19."
	done
	wz_check 7
}
wz_enter_server() {
	local cfg k miss=() out ip ads ad round a log=deploy/.cache/capacity.log
	if wz_own_server; then echo "Own server (row 7): no Oracle server to make."; return; fi
	cfg=$(wz_oci_cfg)
	wz_oci_ok "$cfg" || { wz_say_no "Row 1 first: ${WZ_OCI_WHY}."; return; }
	case $cfg in "$HOME/.oci/"*) ;; *) wz_say_no "$cfg must be inside $HOME/.oci (mounted into the containers)."; return ;; esac
	wz_is_hash "$(wz_getenv SSH_PASSWORD_HASH)" || { wz_say_no "Row 3 first: the SSH password."; return; }
	for k in "OCI_CONFIG=$cfg" "OCI_TENANCY=$WZ_TEN" "OCI_USER=$WZ_USR" "OCI_FINGERPRINT=$WZ_FP" \
		"OCI_REGION=$WZ_REG" "OCI_KEY_FILE=$WZ_KEY"; do
		[ "$(wz_getenv "${k%%=*}")" = "${k#*=}" ] || miss+=("${k%%=*}")
	done
	[ ${#miss[@]} -eq 0 ] || { wz_say_no ".env ${miss[*]} not as in $cfg: row 1, e, then u copies them."; return; }
	wz_need_image || return
	if [ ! -f deploy/.cache/ssh/id_ed25519 ]; then
		echo "Makes the SSH key deploy/.cache/ssh/id_ed25519 (ssh-keygen in $WZ_IMG, no passphrase)."
		echo "OpenTofu puts its public half on the server; make deploy logs in with it."
		wz_yes_no "Make it?" || { echo "Not made."; return; }
		wz_run sh -c 'mkdir -p .cache/ssh && ssh-keygen -q -t ed25519 -N "" -C xmpp-megabox -f .cache/ssh/id_ed25519' ||
			{ wz_say_no "ssh-keygen failed."; return; }
		echo "Made."
	fi
	if [ ! -f "deploy/.cache/images/$WZ_DEB_IMG" ]; then
		echo "Downloads $WZ_DEB_IMG (about 340 MB, once) from cloud.debian.org"
		echo "into deploy/.cache/images (curl in $WZ_IMG), then checks its SHA-512."
		wz_yes_no "Download it?" || { echo "Not downloaded."; return; }
	else
		echo "Checks the SHA-512 of deploy/.cache/images/$WZ_DEB_IMG (sha512sum in $WZ_IMG)."
	fi
	wz_run sh -c "set -e; mkdir -p .cache/images; cd .cache/images
		if [ ! -f $WZ_DEB_IMG ]; then curl -fsSL -o $WZ_DEB_IMG.part $WZ_DEB_DIR/$WZ_DEB_IMG; mv $WZ_DEB_IMG.part $WZ_DEB_IMG; fi
		echo '$WZ_DEB_SHA512  $WZ_DEB_IMG' | sha512sum -c --quiet -" || { wz_say_no "Debian image download or checksum failed."; return; }
	echo "Debian image checked."
	echo "Runs tofu init (the Oracle provider, downloaded once into deploy/.cache/tofu-plugins)"
	echo "and reads OpenTofu's state for a server (deploy/terraform.tfstate). Changes nothing on Oracle."
	wz_yes_no "Run it?" || { echo "Not run."; return; }
	out=$(wz_run sh -c 'mkdir -p .cache/tofu-plugins && tofu init -input=false' 2>&1) ||
		{ printf '%s\n' "$out" | tail -n 5; wz_say_no "tofu init failed."; return; }
	ip=$(wz_tofu_ip)
	if [ -n "$ip" ]; then
		echo "OpenTofu's state has the server: $ip."
		[ "$(wz_getenv SERVER_IP)" = "$ip" ] || wz_save "SERVER_IP=$ip" || return
		wz_done_row 5
		wz_wait_ssh "$ip"
		return
	fi
	cat <<EOF

This creates on your Oracle account ($WZ_REG):
  - a private bucket holding the Debian image, and the imported image
  - a network (VCN, subnet, internet gateway, firewall rules)
  - one A1 server: 2 OCPU, 12 GB RAM, 100 GB disk, Debian 13
The image import takes about 10 minutes. Oracle is often full ("Out of
host capacity"): it tries every availability domain, then waits 5 minutes
and tries again, until there is room; every try is logged in
$log. Ctrl+C stops; e again continues.
When the server is made, .env gets SERVER_IP and OCI_AD_INDEX.
EOF
	wz_ask "Type yes to create them: " a || return
	[ "$a" = yes ] || { echo "Stopped, nothing created."; return; }
	echo "Asks Oracle how many availability domains $WZ_REG has (Oracle's CLI, read-only)."
	ads=$(wz_dc run --rm -T oci --config-file "$cfg" iam availability-domain list -c "$WZ_TEN" \
		--query 'length(data)' --raw-output </dev/null) && [[ $ads =~ ^[1-9]$ ]] ||
		{ wz_say_no "Could not list the availability domains: $ads"; return; }
	mkdir -p deploy/.cache || return
	round=1
	until [ -n "$ip" ]; do
		for ad in $(seq 0 $((ads - 1))); do
			echo "$(date '+%F %T') creating (round $round, availability domain $ad of $ads)"
			if wz_run tofu apply -input=false -auto-approve -var "ad_index=$ad" > deploy/.cache/apply.log 2>&1; then
				ip=$(wz_run tofu output -raw public_ip)
				wz_write_env "OCI_AD_INDEX=$ad" "SERVER_IP=$ip" ||
					{ wz_say_no "Could not write .env: OCI_AD_INDEX=$ad SERVER_IP=$ip"; return; }
				echo "$(date -u +%FT%TZ) $WZ_REG AD $ad round $round: created" >> "$log"
				echo "Created. Saved in .env: OCI_AD_INDEX=$ad, SERVER_IP=$ip."
				break
			fi
			grep -q "Out of host capacity" deploy/.cache/apply.log ||
				{ cat deploy/.cache/apply.log; wz_say_no "Create failed (above, also in deploy/.cache/apply.log)."; return; }
			echo "$(date -u +%FT%TZ) $WZ_REG AD $ad round $round: out of host capacity" >> "$log"
			echo "Oracle: out of A1 capacity there."
		done
		if [ -z "$ip" ]; then
			echo "No A1 capacity in $WZ_REG yet; trying again in 5 minutes (Ctrl+C stops)."
			echo "Oracle's other option: upgrade to Pay As You Go (guide chapter 6, \"Out of host capacity\")."
			sleep 300; round=$((round + 1))
		fi
	done
	wz_done_row 5
	wz_wait_ssh "$ip" || return
	echo "Next: row 2, point your domain's A record at $ip (or type $ip as the domain)."
}

wz_make_hash() { # PASSWORD: prints its SHA-512 crypt hash; talks on stderr
	wz_need_image >&2 || return 1
	echo "Makes the hash with openssl in $WZ_IMG, with no network; the password goes in on stdin." >&2
	wz_yes_no "Run it?" >&2 || { echo "Not run." >&2; return 1; }
	printf '%s' "$1" | docker run --rm -i --network none --entrypoint openssl "$WZ_IMG" passwd -6 -stdin
}

wz_has_check() { case $1 in 1|2|5|6|7) return 0;; esac; return 1; }
wz_check() { # N: clear the old result, run the check, keep the new result
	wz_done_row "$1"
	wz_check_live "$1"
	wz_status_save "$1"
}
wz_check_live() {
	local n=$1 out a ip ok
	case $n in
	1) local cfg; cfg=$(wz_oci_cfg)
		wz_oci_ok "$cfg" || { wz_say_no "Enter the key first (e): $WZ_OCI_WHY."; return; }
		wz_need_docker || return
		echo "Runs Oracle's CLI (image ghcr.io/oracle/oci-cli, about 1.2 GB the first time)"
		echo "with ~/.oci read-only. Sends one signed read-only request (get tenancy) to"
		echo "Oracle in $WZ_REG. Changes nothing."
		wz_yes_no "Run it?" || return
		if out=$(wz_dc run --rm -T oci --config-file "$cfg" iam tenancy get --tenancy-id "$WZ_TEN" \
			--query data.name --raw-output 2>&1 </dev/null); then
			WZ_CHECKED[1]="tenancy $out"; echo "Oracle accepts the key: tenancy $out."
		else WZ_BADCHECK[1]="the Oracle check failed"; wz_say_no "The Oracle check failed:"; printf '%s\n' "$out" | tail -n 3; fi ;;
	2) a=$(wz_getenv DOMAIN); ip=$(wz_getenv SERVER_IP)
		[ -n "$a" ] || { wz_say_no "Enter the domain first (e)."; return; }
		wz_is_ipv4 "$a" && { echo "No domain (an IP address): no A record to check."; return; }
		if [ -z "$ip" ]; then
			if wz_own_server; then wz_say_no "No SERVER_IP yet: enter it in row 7."
			else wz_say_no "No server IP yet: row 5 makes the server and saves it."; fi
			return
		fi
		wz_need_image || return
		echo "Looks up $a through this computer's DNS (getent in $WZ_IMG)."
		echo "Sends a DNS query for $a; compares the answer with SERVER_IP $ip."
		wz_yes_no "Run it?" || return
		out=$(docker run --rm --entrypoint getent "$WZ_IMG" ahostsv4 "$a" 2>/dev/null | awk '{print $1; exit}')
		if [ "$out" = "$ip" ]; then WZ_CHECKED[2]="points at $ip"; echo "$a points at $ip."
		elif [ -z "$out" ]; then WZ_BADCHECK[2]="no A record for $a yet"; wz_say_no "No A record for $a yet (or not seen yet)."
		else WZ_BADCHECK[2]="$a points at $out, not $ip"; wz_say_no "$a points at $out, not $ip."; fi
		echo; wz_dns_records ;;
	5) wz_own_server && { echo "Own server: nothing to check."; return; }
		wz_server_made || { wz_say_no "No server in OpenTofu's state yet: e makes it."; return; }
		wz_need_image || return
		echo "Runs tofu init and tofu output in $WZ_IMG (reads deploy/terraform.tfstate, sends nothing"
		echo "to Oracle), then logs in to the server as debian over SSH and runs one echo."
		wz_yes_no "Run it?" || return
		out=$(wz_run sh -c 'mkdir -p .cache/tofu-plugins && tofu init -input=false' 2>&1) ||
			{ printf '%s\n' "$out" | tail -n 5; WZ_BADCHECK[5]="tofu init failed"; wz_say_no "tofu init failed."; return; }
		ip=$(wz_tofu_ip)
		[ -n "$ip" ] || { WZ_BADCHECK[5]="no server in OpenTofu's state"; wz_say_no "No server in OpenTofu's state."; return; }
		a=$(wz_getenv SERVER_IP)
		[ "$a" = "$ip" ] || { WZ_BADCHECK[5]="SERVER_IP ${a:-not set}, OpenTofu says $ip"
			wz_say_no "SERVER_IP in .env is ${a:-not set}; OpenTofu's server is $ip (e saves it)."; return; }
		if out=$(wz_ssh_up "$ip"); then WZ_CHECKED[5]="SSH works"; echo "Server up: $out"
		else WZ_BADCHECK[5]="no SSH to $ip"; wz_say_no "No SSH login to debian@$ip."; fi ;;
	6) [ "$(wz_getenv SIGNUP)" = gated ] || { echo "The signup page is off: nothing to check."; return; }
		wz_need_image || return
		ok=
		if [ -n "$(wz_getenv SMTP_HOST)" ] && [ -n "$(wz_getenv SMTP_PASSWORD)" ]; then
			echo "Logs in to $(wz_getenv SMTP_HOST) port $(wz_getenv SMTP_PORT) over SSL as $(wz_getenv SMTP_USERNAME)"
			echo "(curl in $WZ_IMG), sends NOOP, quits. Sends no mail. The password goes to curl on stdin."
			if wz_yes_no "Run it?"; then
				if out=$(printf 'user = "%s:%s"\n' "$(wz_esc "$(wz_getenv SMTP_USERNAME)")" "$(wz_esc "$(wz_getenv SMTP_PASSWORD)")" |
					docker run --rm -i --entrypoint curl "$WZ_IMG" -sS --max-time 20 --config - --request NOOP \
					"smtps://$(wz_getenv SMTP_HOST):$(wz_getenv SMTP_PORT)" 2>&1); then
					ok+="email login works"; echo "Email login works."
				else WZ_BADCHECK[6]="email login failed"; wz_say_no "Email login failed: $(printf '%s' "$out" | tail -n 1)"; fi
			fi
		fi
		if [ -n "$(wz_getenv TURNSTILE_SECRET)" ]; then
			echo "Sends TURNSTILE_SECRET and a made-up token to Cloudflare (challenges.cloudflare.com,"
			echo "who made the key; curl in $WZ_IMG). A right secret gets \"invalid-input-response\" back."
			if wz_yes_no "Run it?"; then
				out=$(printf '%s' "$(wz_getenv TURNSTILE_SECRET)" | docker run --rm -i --entrypoint curl "$WZ_IMG" -sS --max-time 20 \
					--data-urlencode secret@- --data response=wizard-check \
					https://challenges.cloudflare.com/turnstile/v0/siteverify 2>&1)
				case $out in
					*invalid-input-secret*) WZ_BADCHECK[6]="Cloudflare refused the Turnstile secret"; wz_say_no "Cloudflare refused the Turnstile secret." ;;
					*invalid-input-response*|*'"success":true'*) ok+="${ok:+, }Turnstile secret works"; echo "Cloudflare accepts the Turnstile secret." ;;
					*) WZ_BADCHECK[6]="Turnstile check failed"; wz_say_no "Turnstile check failed: $out" ;;
				esac
			fi
		fi
		[ -n "${WZ_BADCHECK[6]:-}" ] || [ -z "$ok" ] || WZ_CHECKED[6]=$ok ;;
	7) wz_own_server || { echo "Off: nothing to check."; return; }
		[ -f deploy/.cache/ssh/id_ed25519 ] || { wz_say_no "No deploy key deploy/.cache/ssh/id_ed25519 yet: e makes it and puts it on the server (guide chapter 19)."; return; }
		wz_need_image || return
		for a in "$(wz_getenv SERVER_SSH)" $(wz_getenv RELAY); do
			echo "Logs in to $a with the deploy key (ssh in $WZ_IMG) and runs true. A new"
			echo "host's key is added to deploy/.cache/ssh/known_hosts."
			wz_yes_no "Run it?" || return
			if out=$(docker run --rm --user "$WZ_UID:$WZ_GID" -v "$PWD/deploy/.cache/ssh:/ssh" --entrypoint ssh "$WZ_IMG" \
				-F /dev/null -i /ssh/id_ed25519 -o IdentitiesOnly=yes -o BatchMode=yes -o ConnectTimeout=10 \
				-o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=/ssh/known_hosts "$a" true 2>&1); then
				echo "Login to $a works."
			else WZ_BADCHECK[7]="no login to $a"; wz_say_no "No login to $a: $(printf '%s' "$out" | tail -n 1)"; return; fi
		done
		WZ_CHECKED[7]="login works" ;;
	esac
}
wz_esc() { local s=${1//\\/\\\\}; printf '%s' "${s//\"/\\\"}"; } # for curl's --config

wz_open_row() {
	local n=$1 k keys
	while :; do
		wz_state "$n"
		echo
		case $WZ_ST in done) k="${DIM}✓ $WZ_VAL$R";; bad) k="${RED}! $WZ_VAL$R";; *) k="$WZ_VAL";; esac
		printf '%s%d  %s%s   %s\n' "$B" "$n" "${WZ_NAMES[$n]}" "$R" "$k"
		wz_info "$n"
		keys="e enter   "; wz_has_check "$n" && keys+="c check   "; keys+="m more info   b back"
		echo; echo "$keys"
		wz_ask "> " k || return
		case $k in
			e) wz_enter "$n" ;;
			c) wz_has_check "$n" && wz_check "$n" ;;
			m) wz_more "$n" ;;
			b|q|"") return ;;
		esac
	done
}

do_setup_oracle() { wz_open_row 1; }
do_setup_domain() { wz_open_row 2; }
do_setup_ssh() { wz_open_row 3; }
do_setup_email() { wz_open_row 4; }
do_setup_server() { wz_open_row 5; }
do_setup_signup() { wz_open_row 6; }
do_setup_ownserver() { wz_open_row 7; }
do_setup_bridges() { wz_open_row 8; }
do_setup_features() { wz_open_row 9; }
do_setup_countries() { wz_open_row 10; }
do_setup_observability() { wz_open_row 11; }
do_setup_retention() { wz_open_row 12; }
do_setup_welcome() { wz_open_row 13; }
do_setup_next() {
	local n missing=()
	printf '%s%s%s\n' "$B" "$(wz_progress)" "$R"
	for n in 1 2 3 4 5 7; do
		[ "$n" != 7 ] || wz_own_server || continue
		wz_state "$n"
		[ "$WZ_ST" = "done" ] && continue
		[ "$WZ_ST" = na ] && continue
		missing+=("${WZ_NAMES[$n]}: ${WZ_VAL:-not set}")
	done
	if [ ${#missing[@]} -eq 0 ]; then
		echo "Every required value is set."
		if [ -n "$(wz_dns_records)" ]; then
			echo
			wz_dns_records
			echo
			echo "Then, from this folder on your computer: make deploy"
		else
			echo "Next, from this folder on your computer: make deploy"
		fi
		echo "It copies the settings to the server (guide chapter 7)."
	else
		echo
		echo "Still to do:"
		printf '  %s\n' "${missing[@]}"
		echo
		echo "Open a row above (e enters it); run this row again to see what is left."
	fi
	echo
	echo "Optional: signup page, own server, bridges, features."
	echo "After changing DOMAIN, go back to the menu; it starts again with the new name."
}

usage() {
	cat <<EOF
${B}./admin.sh${R}: a menu over prosodyctl on this server (guide chapter 22),
and the Setup screen for the values make deploy needs.

Run it in the repo folder on your computer before deploy (Setup), or on
the server after deploy (everything else). ${B}./admin.sh setup${R} opens
Setup directly; with no DOMAIN in .env the menu starts there.

With a terminal and fzf (make deploy installs it):
  type a word     searches every row of every screen, hidden search
                  words included (error texts such as not-authorized)
  arrows, Enter   move, run the row
  Esc             back one screen; quits on the first screen
  Ctrl+/          hides or shows the help pane
  Ctrl+C          stops a row, at a question too; the menu comes back
Without fzf, or through a pipe: numbered lines.
  a number        runs that row; 0 goes back
  a word          searches every row; ?N shows row N's help; q quits

Marks: ${SCREEN_MARK:-›} opens a screen. ${RED}!${R} asks before it runs (hard to undo).
Every row prints its command (${CYA}\$ ...${R}) before it runs, so you learn
them as you go. NO_COLOR=1 turns colour off.
EOF
}

SCREEN_MARK='›'
case "${LC_ALL:-${LC_CTYPE:-${LANG:-}}}" in *UTF-8*|*utf-8*|*utf8*|*UTF8*) ;; *) SCREEN_MARK='>' ;; esac
PAD=$(printf '%*s' 240 '')

padto() { printf '%s%*s' "$1" $(($2 - ${#1})) ''; } # padto TEXT WIDTH, by characters
declare -A TITLE CRUMB
for id in "${ORDER[@]}"; do
	case $id in s_*) TITLE[$id]="${LABEL[$id]} $SCREEN_MARK" ;; *) TITLE[$id]=${LABEL[$id]} ;; esac
	if [ "${IN[$id]}" = main ]; then CRUMB[$id]=${TITLE[$id]}; else CRUMB[$id]="${LABEL[${IN[$id]}]} $SCREEN_MARK ${LABEL[$id]}"; fi
done
list_line() { # list_line ID LABEL WIDTH
	local mark='  ' n nc room
	row_note_load "$1"; n=$ROW_NOTE; nc=$ROW_NOTE_COLOR; room=$((${LW:-1000} - $3 - 4))
	[ -n "${DANGER[$1]:-}" ] && mark="$RED!$R "
	if [ ${#n} -gt "$room" ]; then n=${n:0:room+1}; n=${n%[,;]*}; fi
	{ [ ${#n} -gt "$room" ] || [ "$room" -lt 8 ]; } && n=''
	printf '%s\t%s\t%s%s%*s  %s%s%s%s%s%s %s%s\n' "$1" "${QFOR:-}" "$mark" "$2" $(($3 - ${#2})) '' "$nc" "$n" "$R" \
		"$PAD" "$HID" "${TAGS[$1]:-}" "${LABEL[${IN[$1]}]:-}" "$R"
}
list_width() { # list_width -> the list's text width, beside fzf's help pane
	local c=${FZF_COLUMNS:-} p
	[ -n "$c" ] || c=$(stty size 2>/dev/null </dev/tty)
	c=${c##* }; [ "$c" -gt 0 ] 2>/dev/null || c=80
	p=$((c * 45 / 100)); [ "$p" -ge 54 ] && c=$((c - p))
	echo $((c - 3))
}
screen_rows() { # screen_rows SCREEN -> its rows, in order
	local id; for id in "${ORDER[@]}"; do [ "${IN[$id]}" = "$1" ] && printf '%s\n' "$id"; done
}
rows_here() { # rows_here SCREEN -> list lines of one screen
	local id w=0 t; local -a ids
	mapfile -t ids < <(screen_rows "$1")
	for id in "${ids[@]}"; do t=${TITLE[$id]}; [ ${#t} -gt "$w" ] && w=${#t}; done
	for id in "${ids[@]}"; do list_line "$id" "${TITLE[$id]}" "$w"; done
}
rank_rows() { # rank_rows QUERY -> "TIER ID" lines, best first
	local q=${1,,} id l all w t; local -a words b1 b2 b3 b4 b5
	read -ra words <<<"$q"
	for id in "${ORDER[@]}"; do
		l=${LABEL[$id],,}
		all=" $l ${NOTE[$id]:-} ${TAGS[$id]:-} ${LABEL[${IN[$id]}]:-} "; all=${all,,}; all=${all//[,;:().\"]/ }
		if [[ $l == *"$q"* ]]; then t=1; else t=2; fi
		for w in "${words[@]}"; do
			if [[ $all != *"$w"* ]]; then t=5; break; fi
			[[ $l == *"$w"* ]] && continue
			if [[ $all == *" $w "* ]]; then [ $t -lt 3 ] && t=3; else t=4; fi
		done
		case $t in 1) b1+=("$id") ;; 2) b2+=("$id") ;; 3) b3+=("$id") ;; 4) b4+=("$id") ;; 5) b5+=("$id") ;; esac
	done
	for id in "${b1[@]}"; do echo "1 $id"; done; for id in "${b2[@]}"; do echo "2 $id"; done
	for id in "${b3[@]}"; do echo "3 $id"; done; for id in "${b4[@]}"; do echo "4 $id"; done
	for id in "${b5[@]}"; do echo "5 $id"; done
}
rows_all() { # rows_all QUERY -> every row of every screen, with its path, best first
	local id w=0 t; local -a ids
	mapfile -t ids < <(rank_rows "$1" | cut -d' ' -f2)
	for id in "${ids[@]}"; do t=${CRUMB[$id]}; [ ${#t} -gt "$w" ] && w=${#t}; done
	for id in "${ids[@]}"; do list_line "$id" "${CRUMB[$id]}" "$w"; done
}

row_help() { # row_help ID -> the help pane
	local id=$1
	[ -n "${LABEL[$id]:-}" ] || { printf 'Back to the screen before.\n'; return; }
	printf '%s%s%s\n' "$B" "${CRUMB[$id]}" "$R"
	case $id in
	s_setup) printf '%sNow: %s%s\n' "$DIM" "$(wz_progress)" "$R" ;;
	setup_*) printf '%sNow: %s%s\n' "$DIM" "$(row_note "$id")" "$R" ;;
	esac
	[ -n "${DANGER[$id]:-}" ] && printf '%s! Asks first: %s%s\n' "$RED" "${DANGER[$id]}" "$R"
	printf '\n%s\n' "${HELP[$id]:-}"
	case $id in
	s_*) printf '\n%sRows:%s\n' "$B" "$R"; local r
		while IFS= read -r r; do printf '  %s\n' "${LABEL[$r]}"; done < <(screen_rows "$id") ;;
	esac
	[ -n "${RUNS[$id]:-}" ] && printf '\n%sRuns:%s\n  %s%s\n' "$B" "$R" "$CYA\$ ${RUNS[$id]//$'\n'/$R$'\n'  $CYA\$ }" "$R"
	[ -n "${CHANGES[$id]:-}" ] && printf '\n%sChanges:%s %s\n' "$B" "$R" "${CHANGES[$id]}"
	[ -n "${FAILS[$id]:-}" ] && printf '\n%sIf it fails:%s %s\n' "$B" "$R" "${FAILS[$id]}"
	[ -n "${TAGS[$id]:-}" ] && printf '\n%sAlso found by: %s%s\n' "$DIM" "${TAGS[$id]}" "$R"
}

wrap() { # wrap WIDTH: word-wrap stdin; an indented line (a list item) hangs 2 more
	awk -v w="$1" '{
		match($0, /^ */); ind = RLENGTH; h = ind ? ind + 2 : 0; hang = ""; for (k = 0; k < h; k++) hang = hang " "
		n = split(substr($0, ind + 1), word, " "); line = substr($0, 1, ind); len = ind; first = 1
		for (i = 1; i <= n; i++) {
			if (!first && len + 1 + length(word[i]) > w) { print line; line = hang word[i]; len = h + length(word[i]); continue }
			line = line (first ? "" : " ") word[i]; len += (first ? 0 : 1) + length(word[i]); first = 0
		}
		print line }'
}

case "${1:-}" in
--row-help) # in fzf's pane: wrapped at words, list items hang
	if [ -n "${FZF_PREVIEW_COLUMNS:-}" ]; then row_help "${2:-}" | wrap "$((FZF_PREVIEW_COLUMNS - 1))"; else row_help "${2:-}"; fi
	exit 0 ;;
--rows) LW=$(list_width) QFOR=${FZF_QUERY:-}; if [ -n "${FZF_QUERY:-}" ]; then rows_all "$FZF_QUERY"; else rows_here "${2:-main}"; fi; exit 0 ;;
--enter) # --enter SCREEN QFOR
	if [ "${3:-}" = "${FZF_QUERY:-}" ]; then
		[ "${FZF_MATCH_COUNT:-1}" != 0 ] && echo accept
	else
		if [ -n "${FZF_QUERY:-}" ]; then id=$(rank_rows "$FZF_QUERY" | sed -n 's/^[1-4] //p' | head -n 1)
		else id=$(screen_rows "${2:-main}" | head -n 1); fi
		[ -n "$id" ] && echo "become(printf %s $id)"
	fi
	exit 0 ;;
-h|--help) usage; exit 0 ;;
setup) S_START=s_setup ;;
'') ;;
*) printf 'Unknown argument: %s\n\n' "$1" >&2; usage >&2; exit 2 ;;
esac

if [ -z "${S_START:-}" ] && [ -z "$D" ]; then
	printf '%sNo DOMAIN in .env yet: opening Setup.%s\n' "$YEL" "$R"
	S_START=s_setup
fi

VER='' VER_TRIED=0
header() { # header SCREEN -> two lines: server and state, then where you are
	local st
	if [ "$1" = s_setup ]; then
		local shown; shown=$(sed -n 's/^DOMAIN=//p' .env 2>/dev/null | tail -n 1)
		printf '%s Setup %s %s%s%s  %s%s%s\n' "$REV$B" "$R" "$B" "${shown:-no domain yet}" "$R" "$DIM" "$(wz_progress)" "$R"
	elif [ -z "$D" ]; then
		printf '%s Prosody admin %s %s(no DOMAIN yet)%s  %s● setup needed%s\n' "$REV$B" "$R" "$B" "$R" "$YEL" "$R"
	else
		if [ "$VER_TRIED" = 0 ]; then
			VER_TRIED=1
			VER=$(docker compose exec -T prosody prosodyctl shell server version </dev/null 2>/dev/null | sed -n 's/^OK: //p')
		fi
		st=$(docker compose ps prosody --format '{{.State}}' 2>/dev/null)
		case $st in running) st="${GRN}● running$R" ;; '') st="${RED}● not running$R" ;; *) st="$RED● $st$R" ;; esac
		printf '%s Prosody admin %s %s%s%s  %s  %s%s%s\n' "$REV$B" "$R" "$B" "$D" "$R" "$st" "$DIM" "${VER:+Prosody $VER}" "$R"
	fi
	if [ "$1" = main ]; then printf '%sadmin%s' "$B" "$R"; else printf '%sadmin %s %s%s' "$B" "$SCREEN_MARK" "${LABEL[$1]}" "$R"; fi
}

USE_FZF=0
[ -t 0 ] && [ -t 1 ] && command -v fzf >/dev/null 2>&1 && USE_FZF=1

choose_fzf() { # choose_fzf SCREEN -> the chosen row id; 1 back, 2 redraw
	local back=Back hdr out q rc
	[ "$1" = main ] && back=Quit
	hdr="$(header "$1")"$'\n'"${DIM}type to search all · Enter runs · Esc $back · Ctrl+/ help$R"
	printf -v q '%q' "$SELF"
	LW=$(list_width)
	out=$(rows_here "$1" | ADMIN_IN_FZF=1 fzf --ansi --reverse --no-hscroll --ellipsis='' \
		--delimiter=$'\t' --with-nth=3.. --exact --no-sort --info=inline-right --wrap-sign='  ' \
		--prompt="search: " --header="$hdr" --header-first \
		--bind="change:reload-sync($q --rows $1)" --bind="enter:transform($q --enter $1 {2})" --bind='ctrl-/:toggle-preview' \
		--preview="$q --row-help {1}" \
		--preview-window='right,45%,wrap,border-left,<54(down,40%,wrap,border-top)'); rc=$?
	case $rc in 0) printf '%s' "${out%%$'\t'*}" ;; 1) return 2 ;; *) return 1 ;; esac
}

choose_line() { # choose_line SCREEN -> the chosen row id; 1 back, 2 redraw, 3 quit
	local -a ids found; local id n i w=0 t
	mapfile -t ids < <(screen_rows "$1")
	for id in "${ids[@]}"; do t=${TITLE[$id]}; [ ${#t} -gt "$w" ] && w=${#t}; done
	{
		printf '\n'; header "$1"; printf '\n'
		for i in "${!ids[@]}"; do
			id=${ids[$i]}; t='  '; [ -n "${DANGER[$id]:-}" ] && t="$RED!$R "
			row_note_load "$id"
			printf '  %2d %s%s  %s%s%s\n' $((i + 1)) "$t" "$(padto "${TITLE[$id]}" "$w")" "$ROW_NOTE_COLOR" "$ROW_NOTE" "$R"
		done
		if [ "$1" = main ]; then printf '   q   Quit\n'; else printf '   0   Back\n'; fi
	} >&2
	while :; do
		ask "Number, a word to search, ?N for help, or q:" || return 3
		case $REPLY in
		q|quit|exit) return 3 ;;
		0) [ "$1" = main ] && return 3; return 1 ;;
		'') return 2 ;;
		\?[0-9]*) n=${REPLY#\?}; [ "$n" -ge 1 ] 2>/dev/null && [ "$n" -le ${#ids[@]} ] && row_help "${ids[$((n - 1))]}" >&2 ;;
		*[!0-9]*)
			mapfile -t found < <(rank_rows "$REPLY" | sed -n 's/^[1-4] //p')
			if [ ${#found[@]} -eq 0 ]; then echo "Nothing matches \"$REPLY\"." >&2; continue; fi
			w=0; for id in "${found[@]}"; do t=${CRUMB[$id]}; [ ${#t} -gt "$w" ] && w=${#t}; done
			for i in "${!found[@]}"; do id=${found[$i]}
				row_note_load "$id"
				printf '  %2d   %s  %s%s%s\n' $((i + 1)) "$(padto "${CRUMB[$id]}" "$w")" "$ROW_NOTE_COLOR" "$ROW_NOTE" "$R" >&2; done
			ask "Number (Enter = none):" || return 3
			[ "$REPLY" -ge 1 ] 2>/dev/null && [ "$REPLY" -le ${#found[@]} ] && { printf '%s' "${found[$((REPLY - 1))]}"; return 0; } ;;
		*) [ "$REPLY" -ge 1 ] 2>/dev/null && [ "$REPLY" -le ${#ids[@]} ] && { printf '%s' "${ids[$((REPLY - 1))]}"; return 0; }
			echo "No row $REPLY." >&2 ;;
		esac
	done
}

ask() { printf '%s%s%s ' "$B" "$1" "$R" >&2; read -r REPLY; }
askjid() {
	ask "$1" || return 1
	case $REPLY in '') echo "Not done: no account given."; return 1 ;; *[[:space:]]*) echo "Not done: no spaces in an address."; return 1 ;; esac
	case $REPLY in *@*) J=$REPLY ;; *) J=$REPLY@$D ;; esac
}
askroom() {
	ask "Group chat (name or address):" || return 1
	case $REPLY in '') echo "Not done: no room given."; return 1 ;; *[[:space:]]*) echo "Not done: no spaces in an address."; return 1 ;; esac
	case $REPLY in *@*) ROOM=$REPLY ;; *) ROOM=$REPLY@$MUC ;; esac
}
askdomain() {
	ask "Other server's domain (the part after @):" || return 1
	case $REPLY in ''|*[!A-Za-z0-9.-]*) echo "Not done: a domain has only letters, digits, . and -."; return 1 ;; esac
	OTHER=$REPLY
}
confirm() { # confirm TEXT -> 0 when the answer is yes
	printf '%s%s%s\n' "$YEL" "$1" "$R"
	ask "Type yes to go on:" || return 1
	[ "$REPLY" = yes ] || { echo "Not done."; return 1; }
}
askpass() { # askpass -> P, typed twice, not shown on a terminal
	local p2
	[ -t 0 ] && stty -echo
	ask "Password:"; P=$REPLY; echo >&2
	ask "Password again:"; p2=$REPLY; echo >&2
	[ -t 0 ] && stty echo
	if [ -z "$P" ] || [ "$P" != "$p2" ]; then echo "Not done: the passwords are empty or differ."; return 1; fi
}

FAILED=0
show() { printf '%s  $ %s%s\n' "$CYA" "$*" "$R"; }
paint() { # colour Prosody's OK: and Error: lines
	sed -e "s/^OK: .*/$GRN&$R/" -e "s/^Error: .*/$RED&$R/"
}
pc() {
	local out rc
	show "prosodyctl $*"
	out=$(docker compose exec -T prosody prosodyctl "$@" </dev/null 2>&1); rc=$?
	[ -n "$out" ] && paint <<<"$out"
	if [ $rc -ne 0 ] || grep -q '^Error:' <<<"$out"; then FAILED=1; return 1; fi
}
dc() { # show and run a docker compose command
	show "docker compose $*"
	docker compose "$@" </dev/null 2>&1 || { FAILED=1; return 1; }
}
errlog() { # errlog N: Prosody's last N log lines; errors only at OBSERVABILITY off
	local out
	show "docker compose logs --tail $1 prosody"
	out=$(docker compose logs --tail "$1" prosody </dev/null 2>&1) || { printf '%s\n' "$out"; FAILED=1; return 1; }
	if [ -n "$out" ]; then printf '%s\n' "$out"; else echo "No lines: no errors since Prosody started."; fi
}
lua() {
	printf '> %s\n' "$1" | docker compose exec -T prosody prosodyctl shell 2>&1 | sed -n 's/^| Result: //p'
}
pw_cmd() { # pw_cmd SUBCOMMAND JID: adduser or passwd, password on stdin
	show "prosodyctl $1 $2   (password on stdin)"
	local out rc
	out=$(printf '%s\n%s\n' "$P" "$P" | docker compose exec -T prosody prosodyctl "$1" "$2" 2>&1); rc=$?
	out=$(grep -v 'password:' <<<"$out")
	[ -n "$out" ] && paint <<<"$out"
	if [ $rc -ne 0 ] || grep -q '^Error:' <<<"$out"; then FAILED=1; return 1; fi
}
deleted_before() { # deleted_before NAME -> 0 deleted, 1 never, 2 could not check
	local t
	show "check: was $1@$D ever deleted? (mod_tombstones store)"
	t=$(lua "require 'prosody.core.storagemanager'.open('$D', 'tombstones', 'map'):get(nil, '$1')")
	[ -n "$t" ] || return 2
	[ "$t" != nil ]
}
disabled_check() { # disabled_check NAME -> prints true/false
	show "check: is $1@$D disabled? (usermanager.user_is_enabled)"
	lua "return require 'prosody.core.usermanager'.user_is_enabled('$1', '$D') == false"
}
okname() { case $1 in ''|*[!A-Za-z0-9._-]*) return 1 ;; esac; }

do_about() { usage; }

do_tr_login() {
	askjid "Account that cannot log in:" || return
	local u=${J%@*} h=${J#*@}
	[ "$h" = "$D" ] || { echo "Not done: $J is not on $D."; return; }
	okname "$u" || { echo "Not done: $u has characters an account name here cannot have."; return; }
	printf '\n%s1. Does it exist?%s\n' "$B" "$R"
	local pat=${u//./%.}; pat=${pat//-/%-}
	local found; found=$(pc shell user list "$D" "^$pat\$"); printf '%s\n' "$found"
	if grep -q 'Showing 0 of' <<<"$found"; then
		echo "No such account on $D: a typo, or it was deleted. Nothing else to check."; return
	fi
	printf '\n%s2. Is it disabled?%s\n' "$B" "$R"
	local dis; dis=$(disabled_check "$u")
	sed '$d' <<<"$dis"
	case $(tail -n 1 <<<"$dis") in true) echo "Yes: it is disabled." ;; false) echo "No." ;; *) echo "Could not check."; FAILED=1 ;; esac
	printf '\n%s3. When was it last online?%s\n' "$B" "$R"
	pc shell user activity "$J"
	printf '\n%s4. Is it online now?%s\n' "$B" "$R"
	pc shell c2s show "$J"
	printf '\n%sWhat the app says, and the fix:%s\n' "$B" "$R"
	echo "  not-authorized: wrong password. Fix: a password reset link."
	echo "  temporary-auth-failure: too many failed logins from that address (5 per 30 s)."
	echo "    Over port 443, Tor and I2P all apps share one address: anyone's failures"
	echo "    block them all. Clears about 30 s after the failures stop; 5222 is not affected."
	echo "  Account disabled: fix: enable it."
	echo "  It cannot connect at all: Something is wrong, \"The server is down\"."
	if [ "$(tail -n 1 <<<"$dis")" = true ]; then
		confirm "It is disabled. Enable $J now?" && pc shell user enable "$J"
	else
		ask "Make a password reset link for $J now? Type yes:" && [ "$REPLY" = yes ] && pc shell invite create_reset "$J"
	fi
}

do_tr_lost() {
	askjid "Account of the lost device:" || return
	printf '\n%sIts apps (clients):%s\n' "$B" "$R"
	pc shell user clients "$J"
	echo
	echo "An app that signs in with the password logs straight back in after a revoke;"
	echo "a new password is what locks the lost device out."
	confirm "Set a new password for $J now? Every app of it is signed out at once." || return
	askpass || return
	pw_cmd passwd "$J" || return
	echo "Give the person the new password for their other devices."
	printf '\n%sIts apps now:%s\n' "$B" "$R"
	pc shell user clients "$J"
	echo "An app listed with a token (not \"password\") can still sign in: Accounts, \"Revoke a device\"."
}

do_tr_federation() {
	askdomain || return
	printf '\n%s1. Does it answer?%s\n' "$B" "$R"
	pc shell xmpp ping "$D" "$OTHER"
	printf '\n%s2. Connections to it now:%s\n' "$B" "$R"
	pc shell s2s show "$OTHER"
	printf '\n%sWhat it means:%s\n' "$B" "$R"
	echo "  pong: the servers talk. Check the contact: subscribed, not blocked, the address spelled right."
	echo "  remote-server-not-found: no DNS for $OTHER, or a typo."
	echo "  remote-server-timeout: $OTHER does not answer (down, or a firewall)."
	echo "  policy-violation or not-allowed: $OTHER refuses this server."
}

do_tr_room() {
	askroom || return
	printf '\n%s1. Who is in it:%s\n' "$B" "$R"
	pc shell muc occupants "$ROOM"
	printf '\n%s2. Owners, admins, members, outcasts (banned):%s\n' "$B" "$R"
	pc shell muc affiliations "$ROOM"
	printf '\n%sWhat the app says (XEP-0045):%s\n' "$B" "$R"
	echo "  forbidden: banned (an outcast in step 2)."
	echo "  registration-required: members-only, and not a member."
	echo "  not-authorized: the room has a password."
	echo "  conflict: that nickname is taken in the room."
	echo "  service-unavailable: the room is full."
	echo "  item-not-found: no such room."
}

do_tr_stranger() {
	printf '\n%s1. Every account:%s\n' "$B" "$R"
	pc shell user list "$D"
	printf '\n%s2. Invites not used yet:%s\n' "$B" "$R"
	pc shell invite list "$D"
	echo
	echo "Accounts come from invite links (chapter 11), or the signup page with SIGNUP=gated."
	echo "Next: Accounts, \"Disable an account\" (reversible) or \"Delete an account\";"
	echo "Invites, \"Revoke an invite\" for links you did not mean to send."
}

do_tr_down() {
	printf '\n%s1. The container:%s\n' "$B" "$R"
	show "docker compose ps prosody --format 'table {{.Service}}\\t{{.State}}\\t{{.Status}}'"
	docker compose ps prosody --format 'table {{.Service}}\t{{.State}}\t{{.Status}}' </dev/null 2>&1 || FAILED=1
	printf '\n%s2. Prosody:%s\n' "$B" "$R"
	pc status
	printf '\n%s3. Its recent log lines (errors only at OBSERVABILITY off):%s\n' "$B" "$R"
	errlog 30
	printf '\n%s4. Apps connected now:%s\n' "$B" "$R"
	pc shell c2s count
	echo
	echo "Container not running: run make deploy from your desktop (chapter 7)."
	echo "Running, and apps still cannot connect: Server, \"Self-checks\"."
}

do_tr_cert() {
	pc check certs
	printf '\n%sThe certs service (it renews on its own):%s\n' "$B" "$R"
	dc logs --tail 10 certs
	echo
	echo "\"Not valid for server-to-server connections to <bridge>\" is expected (chapter 22)."
	echo "Anything about $D itself is a real problem: the certs service's log above says why."
}

askcircle() {
	pc shell circle list "$D" || return 1
	ask "$1" || return 1
	case $REPLY in '') CIRCLE=default ;; -) CIRCLE= ;; *[!a-z0-9-]*) echo "Not done: an id has only a-z, 0-9 and -."; return 1 ;; *) CIRCLE=$REPLY ;; esac
	[ -z "$CIRCLE" ] || pc shell circle members "$D" "$CIRCLE" >/dev/null ||
		{ echo "Not done: no circle with id $CIRCLE (List circles)."; FAILED=1; return 1; }
}
askcircleid() {
	ask "Circle id (List circles):" || return 1
	case $REPLY in ''|*[!a-z0-9-]*) echo "Not done: an id has only a-z, 0-9 and -."; return 1 ;; esac
	CID=$REPLY
}
invite_new() {
	[ "$(sed -n 's/^SIGNUP=//p' .env 2>/dev/null | tail -n 1)" != closed ] ||
		{ echo "Not done: SIGNUP=closed: no new accounts (guide chapter 11)."; FAILED=1; return; }
	askcircle "Circle for the new account (Enter: default, an id, - for none):" || return
	if [ -n "$CIRCLE" ]; then pc shell invite create_account "$D" --group "$CIRCLE"; else pc shell invite create_account "$D"; fi
}
do_acct_list() { pc shell user list "$D"; }
do_acct_add() {
	ask "New account name (letters, digits, . _ -):" || return; local u=$REPLY
	okname "$u" || { echo "Not done: use only letters, digits, . _ -"; return; }
	deleted_before "$u"
	case $? in
	0) echo "Not done: $u@$D was deleted before. Contacts would get \"gone\" from it; pick another name."; FAILED=1; return ;;
	2) echo "Not done: could not check (is Prosody running?)."; FAILED=1; return ;;
	esac
	askpass || return
	pw_cmd adduser "$u@$D" || return
	askcircle "Circle for $u@$D (Enter: default, an id, - for none):" || return
	[ -z "$CIRCLE" ] || pc shell circle add "$D" "$CIRCLE" "$u@$D"
}
do_acct_invite() { invite_new; }
do_acct_reset() { askjid "Account:" || return; pc shell invite create_reset "$J"; }
do_acct_passwd() {
	askjid "Account:" || return
	confirm "${DANGER[acct_passwd]}" || return
	askpass || return
	pw_cmd passwd "$J"
}
do_acct_disable() {
	askjid "Account to disable:" || return
	confirm "$J: ${DANGER[acct_disable]}" && pc shell user disable "$J"
}
do_acct_enable() { askjid "Account to enable:" || return; pc shell user enable "$J"; }
do_acct_disabled() {
	show "check: every account on $D, usermanager.user_is_enabled"
	lua "local um = require 'prosody.core.usermanager'; local t = {}; for u in um.users('$D') do if um.user_is_enabled(u, '$D') == false then t[#t+1] = u end end; return #t .. ' disabled: ' .. table.concat(t, ' ')"
}
do_acct_role() {
	askjid "Account:" || return
	pc shell user role "$J" "$D" || return
	ask "New role (prosody:member, prosody:admin, ...; Enter keeps it):" || return
	[ -z "$REPLY" ] && return
	local role=$REPLY
	confirm "$J becomes $role. ${DANGER[acct_role]}" && pc shell user set_role "$J" "$D" "$role"
}
do_acct_activity() { askjid "Account:" || return; pc shell user activity "$J"; }
do_acct_signups() {
	show "check: accounts on $D with the role signup (usermanager.get_users_with_role)"
	lua "local t = require 'prosody.core.usermanager'.get_users_with_role('signup', '$D') or {}; return #t .. ' signups: ' .. table.concat(t, ' ')"
}
do_acct_inactive() { pc shell user list_inactive "$D" 30d; }
do_acct_clients() { askjid "Account:" || return; pc shell user clients "$J"; }
do_acct_revoke() {
	askjid "Account:" || return
	pc shell user clients "$J" || return
	ask "Client ID to revoke (client/...):" || return; local c=$REPLY
	[ -n "$c" ] || { echo "Not done."; return; }
	confirm "$c of $J: ${DANGER[acct_revoke]}" && pc shell user revoke_client "$J" "$c"
}
do_acct_delete() {
	askjid "Account to delete:" || return
	printf '%s%s: %s%s\n' "$YEL" "$J" "${DANGER[acct_delete]}" "$R"
	ask "Type the address again to delete it:" || return
	[ "$REPLY" = "$J" ] || { echo "Not done."; return; }
	pc deluser "$J" || return
	echo "Reloading mod_tombstones, so sign-up refuses the name now (13.0.8 keeps a stale cache):"
	pc shell module reload tombstones "$D"
}
do_sess_online() { pc shell c2s count; pc shell c2s show; }
do_sess_signout() {
	askjid "Account to sign out:" || return
	confirm "$J: ${DANGER[sess_signout]}" && pc shell c2s close "$J"
}
do_sess_s2s() { pc shell s2s show; }
do_sess_ping() { askdomain || return; pc shell xmpp ping "$D" "$OTHER"; }
do_room_list() { pc shell muc list "$MUC"; }
do_room_occupants() { askroom || return; pc shell muc occupants "$ROOM"; }
do_room_members() { askroom || return; pc shell muc affiliations "$ROOM"; }
# The signups chat (mod_signups). Each row works without an owner: Lua in
# the Prosody shell acts as the server itself.
SIG_ROOM="local r = prosody.hosts['$MUC'] and prosody.hosts['$MUC'].modules.muc.get_room_from_jid('signups@$MUC'); if not r then return 'no chat' end;"
sig_fail() { # sig_fail OUT -> 0 when OUT is an error, printed
	case $1 in
	'') echo "Not done: could not check (is Prosody running?)." ;;
	'no chat') echo "Not done: no signups chat. SIGNUP=open or gated makes it, at the next start (chapter 11)." ;;
	*) return 1 ;;
	esac
	FAILED=1
}
sig_jid() { # sig_jid -> J, an account on DOMAIN, safe inside a Lua string
	askjid "Account (name or address):" || return 1
	case $J in *[!A-Za-z0-9._@-]*|*@*@*|@*) echo "Not done: an address is a name, one @, the domain: letters, digits, . _ -."; return 1 ;; esac
	J=${J,,} # Prosody keeps addresses in lower case; the room compares them as given
	case $J in *@"$D") ;; *) echo "Not done: only accounts on $D."; return 1 ;; esac
}
sig_hex() { printf '%s' "$1" | od -An -tx1 -v | tr -d ' \n'; } # quotes and backslashes cannot break the Lua line
SIG_UNHEX="local t = (('%s'):gsub('%%x%%x', function (h) return string.char(tonumber(h, 16)) end));"
do_room_sig_post() {
	local out
	show "check: the signups chat (mod_muc)"
	out=$(lua "$SIG_ROOM return 'ok'"); sig_fail "$out" && return
	ask "Message, one line (Enter: nothing is sent):" || return
	[ -n "$REPLY" ] || { echo "Nothing sent."; return; }
	show "change: one message from signups@$MUC (mod_muc broadcast_message)"
	out=$(lua "$SIG_ROOM $(printf "$SIG_UNHEX" "$(sig_hex "$REPLY")") local st = require 'prosody.util.stanza'; r:broadcast_message(st.message({ from = r.jid; type = 'groupchat'; id = require 'prosody.util.id'.medium() }):text_tag('body', t)); return 'sent'")
	sig_fail "$out" && return
	[ "$out" = sent ] && echo "OK: sent." || { echo "Not done: $out"; FAILED=1; }
}
do_room_sig_kick() {
	local out
	sig_jid || return
	show "change: role none for each place of $J in signups@$MUC (mod_muc set_role)"
	out=$(lua "$SIG_ROOM local n = 0; local nicks = {}; for _, o in r:each_occupant() do if o.bare_jid == '$J' then nicks[#nicks+1] = o.nick end end; for _, nick in ipairs(nicks) do if r:set_role(true, nick, 'none') then n = n + 1 end end; return 'kicked ' .. n")
	sig_fail "$out" && return
	case $out in 'kicked 0') echo "Nothing to do: $J is not in the chat now." ;;
	kicked*) echo "OK: $J kicked, every device. Still a member: back at the next login; ban to keep out." ;;
	*) echo "Not done: $out"; FAILED=1 ;; esac
}
do_room_sig_ban() {
	local out
	sig_jid || return
	show "check: $J and its place in signups@$MUC (mod_muc)"
	out=$(lua "$SIG_ROOM if not require 'prosody.core.usermanager'.user_exists(('$J'):match('^[^@]+'), '$D') then return 'no account' end; return 'aff ' .. (r:get_affiliation('$J') or 'none')")
	sig_fail "$out" && return
	case $out in
	'no account') echo "Not done: no account $J."; FAILED=1; return ;;
	'aff owner') echo "Not done: $J owns the chat (an admin)."; FAILED=1; return ;;
	'aff outcast') echo "Nothing to do: $J is already banned."; return ;;
	aff*) ;; *) echo "Not done: $out"; FAILED=1; return ;; esac
	confirm "$J: ${DANGER[room_sig_ban]}" || return
	show "change: affiliation outcast for $J in signups@$MUC (mod_muc set_affiliation)"
	out=$(lua "$SIG_ROOM local ok, err = r:set_affiliation(true, '$J', 'outcast'); return ok and 'banned' or tostring(err)")
	sig_fail "$out" && return
	[ "$out" = banned ] && echo "OK: $J banned from the signups chat." || { echo "Not done: $out"; FAILED=1; }
}
do_room_sig_unban() {
	local out
	sig_jid || return
	show "change: if banned, affiliation member for a signup, none for others (mod_muc set_affiliation)"
	out=$(lua "$SIG_ROOM if r:get_affiliation('$J') ~= 'outcast' then return 'not banned' end; local roles = require 'prosody.core.usermanager'.get_user_secondary_roles(('$J'):match('^[^@]+'), '$D') or {}; local aff = roles.signup and 'member' or 'none'; local ok, err = r:set_affiliation(true, '$J', aff); return ok and ('unbanned ' .. aff) or tostring(err)")
	sig_fail "$out" && return
	case $out in 'not banned') echo "Nothing to do: $J is not banned." ;;
	'unbanned member') echo "OK: $J is a member again." ;;
	'unbanned none') echo "OK: ban lifted. $J has no role signup, so it is not made a member." ;;
	*) echo "Not done: $out"; FAILED=1 ;; esac
}
do_room_sig_topic() {
	local out
	show "check: the signups chat and its topic (mod_muc)"
	out=$(lua "$SIG_ROOM local _, s = r:get_subject(); return 'topic: ' .. (s or '(none)')")
	sig_fail "$out" && return
	printf '%s\n' "$out"
	ask "New topic, one line (Enter keeps it, - removes it):" || return
	[ -n "$REPLY" ] || { echo "Kept."; return; }
	[ "$REPLY" = - ] && REPLY=
	show "change: the topic of signups@$MUC (mod_muc set_subject, saved)"
	out=$(lua "$SIG_ROOM $(printf "$SIG_UNHEX" "$(sig_hex "$REPLY")") if not r:set_subject(r.jid, t) then return 'unchanged' end; r:save(true); return 'set'")
	sig_fail "$out" && return
	case $out in set) echo "OK: topic set." ;; unchanged) echo "Nothing to do: the topic is already that." ;;
	*) echo "Not done: $out"; FAILED=1 ;; esac
}
do_inv_list() { pc shell invite list "$D"; }
do_inv_new() { invite_new; }
do_inv_revoke() {
	ask "Invite token (from Pending invites):" || return; local t=$REPLY
	case $t in ''|*[!A-Za-z0-9_-]*) echo "Not done: a token has only letters, digits, _ and -."; return ;; esac
	show "prosodyctl shell invite list $D   (is $t pending?)"
	docker compose exec -T prosody prosodyctl shell invite list "$D" </dev/null 2>/dev/null | grep -q "^$t " ||
		{ echo "Not done: no pending invite has the token $t (Invites, \"Pending invites\")."; FAILED=1; return; }
	confirm "${DANGER[inv_revoke]}" && pc shell invite delete "$D" "$t"
}
do_circ_list() { pc shell circle list "$D"; }
do_circ_members() { askcircleid || return; pc shell circle members "$D" "$CID"; }
do_circ_new() {
	ask "Circle name (shown in apps; cannot be changed later):" || return; local n=$REPLY
	case $n in *[![:space:]]*) ;; *) echo "Not done: no name given."; return ;; esac
	local d; d=$(printf '%s' "$n" | tr '[:upper:] ' '[:lower:]-' | tr -cd 'a-z0-9-')
	ask "Circle id (Enter: $d):" || return
	local id=${REPLY:-$d}
	case $id in ''|*[!a-z0-9-]*) echo "Not done: an id has only a-z, 0-9 and -."; return ;; esac
	pc shell circle create "$D" "$id" "$n"
}
do_circ_delete() {
	askcircleid || return
	pc shell circle members "$D" "$CID" || return
	printf '%s%s: %s%s\n' "$YEL" "$CID" "${DANGER[circ_delete]}" "$R"
	ask "Type the id again to delete it:" || return
	[ "$REPLY" = "$CID" ] || { echo "Not done."; return; }
	pc shell circle delete "$D" "$CID"
}
do_circ_add() { askcircleid || return; askjid "Account:" || return; pc shell circle add "$D" "$CID" "$J"; }
do_circ_remove() {
	askcircleid || return; askjid "Account:" || return
	confirm "$J from $CID: ${DANGER[circ_remove]}" && pc shell circle remove "$D" "$CID" "$J"
}
do_circ_add_all() {
	askcircleid || return
	show "check: the accounts of $D not yet in $CID (groups_internal)"
	local out
	out=$(lua "local g = require 'prosody.core.modulemanager'.get_module('$D', 'groups_internal'); if not g.exists('$CID') then return 'no circle' end; local m, t = g.get_members('$CID'), {}; for u in require 'prosody.core.usermanager'.users('$D') do if not m[u] then t[#t+1] = u .. '@$D' end end; table.sort(t); return #t .. ' to add: ' .. table.concat(t, ' ')")
	case $out in '') echo "Not done: could not check (is Prosody running?)."; FAILED=1; return ;;
	'no circle') echo "Not done: no circle with id $CID (List circles)."; FAILED=1; return ;;
	'0 to add: ') echo "Nothing to do: every account is in $CID."; return ;; esac
	printf '%s\n' "${out#*: }" | tr ' ' '\n'
	confirm "${out%% *} accounts join $CID. ${DANGER[circ_add_all]}" && pc shell circle add_all "$D" "$CID"
}
do_circ_topic() {
	askcircleid || return
	local room out hex
	room="local g = require 'prosody.core.modulemanager'.get_module('$D', 'groups_internal'); if not g.exists('$CID') then return 'no circle' end; local r; for _, c in ipairs(g.get_group_chats('$CID') or {}) do if not c.deleted then r = prosody.hosts['$MUC'].modules.muc.get_room_from_jid(c.jid); break end end; if not r then return 'no chat' end;"
	show "check: the chat of $CID and its topic (mod_muc)"
	out=$(lua "$room local _, s = r:get_subject(); return r.jid .. ' topic: ' .. (s or '(none)')")
	case $out in '') echo "Not done: could not check (is Prosody running?)."; FAILED=1; return ;;
	'no circle') echo "Not done: no circle with id $CID (List circles)."; FAILED=1; return ;;
	'no chat') echo "Not done: $CID has no group chat."; FAILED=1; return ;; esac
	printf '%s\n' "$out"
	ask "New topic, one line (Enter keeps it, - removes it):" || return
	[ -n "$REPLY" ] || { echo "Kept."; return; }
	[ "$REPLY" = - ] && REPLY=
	# hex, so quotes and backslashes in the text cannot break the Lua line
	hex=$(printf '%s' "$REPLY" | od -An -tx1 -v | tr -d ' \n')
	show "change: the topic of $CID's chat (mod_muc set_subject, saved)"
	out=$(lua "$room local t = (('$hex'):gsub('%x%x', function (h) return string.char(tonumber(h, 16)) end)); if not r:set_subject(r.jid, t) then return 'unchanged' end; r:save(true); return 'set'")
	case $out in set) echo "OK: topic set." ;; unchanged) echo "Nothing to do: the topic is already that." ;;
	*) echo "Not done: could not set it (is Prosody running?)."; FAILED=1 ;; esac
}
do_srv_status() { pc status; pc shell server version; pc shell server uptime; pc shell server memory; }
do_srv_checks() {
	pc check config; pc check dns; pc check certs
	printf '\n%sExpected on this stack (chapter 22), not problems:%s\n' "$B" "$R"
	echo "  (IPv6): the server has no IPv6 address and no AAAA record."
	echo "  unknown Direct TLS ... port: 443: the edge on 443 hands it to Prosody."
	echo "  No _xmpps-server SRV record ... for a component: that record is optional."
	echo "  Not valid for server-to-server connections to a bridge: bridges serve this server only."
}
do_srv_connectivity() { confirm "${DANGER[srv_connectivity]}" && pc check connectivity; }
do_srv_errors() { errlog 50; }
do_srv_authentik() {
	local t ip
	t=$(sed -n 's/^SERVER_SSH=//p' .env 2>/dev/null | tail -n 1)
	ip=$(sed -n 's/^SERVER_IP=//p' .env 2>/dev/null | tail -n 1)
	[ -n "$t" ] || t=debian@${ip:-SERVER_IP}
	printf 'On your computer, in the repo folder (Ctrl+C closes it):\n\n'
	printf '  ssh -i deploy/.cache/ssh/id_ed25519 -o IdentitiesOnly=yes -N -L 9000:127.0.0.1:9000 %s\n\n' "$t"
	printf 'Then open http://localhost:9000/if/admin/\n'
	printf 'First time: http://localhost:9000/ asks for the akadmin email and\n'
	printf 'password (guide chapter 11). Port 9000 busy on your computer: use\n'
	printf -- '-L 9001:... and localhost:9001. Only with SIGNUP=gated.\n'
	printf 'Asked for a password: ssh found no key there; cd to the repo folder.\n'
}
do_srv_grafana() {
	local t ip
	t=$(sed -n 's/^SERVER_SSH=//p' .env 2>/dev/null | tail -n 1)
	ip=$(sed -n 's/^SERVER_IP=//p' .env 2>/dev/null | tail -n 1)
	[ -n "$t" ] || t=debian@${ip:-SERVER_IP}
	printf 'On your computer, in the repo folder (Ctrl+C closes it):\n\n'
	printf '  ssh -i deploy/.cache/ssh/id_ed25519 -o IdentitiesOnly=yes -N -L 3000:127.0.0.1:3000 %s\n\n' "$t"
	printf 'Then open http://localhost:3000/ and log in as admin. The password,\n'
	printf 'on the server, in the stack folder: cat data/grafana-secret/admin_pass\n'
	printf 'It does not log in: Server row "Grafana password back to the file".\n'
	printf 'Port 3000 busy on your computer: use -L 3001:... and localhost:3001.\n'
	printf 'Only with OBSERVABILITY=full.\n'
	printf 'Asked for a password: ssh found no key there; cd to the repo folder.\n'
}
do_srv_grafana_pass() {
	local out
	[ "$(sed -n 's/^OBSERVABILITY=//p' .env 2>/dev/null | tail -n 1)" = full ] ||
		{ echo "Not done: OBSERVABILITY is not full, so Grafana is not running."; FAILED=1; return; }
	printf '%s%s%s\n' "$YEL" "${DANGER[srv_grafana_pass]}" "$R"
	ask "Type yes to do it:" || return
	[ "$REPLY" = yes ] || { echo "Not done."; return; }
	show "docker compose exec -T grafana grafana cli admin reset-admin-password --password-from-stdin < data/grafana-secret/admin_pass"
	out=$(docker compose exec -T grafana grafana cli --homepath /usr/share/grafana admin reset-admin-password \
		--password-from-stdin < data/grafana-secret/admin_pass 2>&1) || { printf '%s\n' "$out"; FAILED=1; return; }
	echo "Done: log in as admin with the password in data/grafana-secret/admin_pass."
}
obs_level() { local v; v=$(sed -n 's/^OBSERVABILITY=//p' .env 2>/dev/null | tail -n 1); echo "${v:-off}"; }
jsudo() { # sets JS to (sudo) when this user cannot read the whole system journal
	JS=()
	[ "$(id -u)" = 0 ] && return
	case " $(id -nG) " in *" adm "*|*" systemd-journal "*|*" wheel "*) return ;; esac
	JS=(sudo)
}
project() { docker compose config 2>/dev/null | sed -n '1s/^name: //p'; }
pick_service() { # SVC: a service of this stack, asked for
	local svcs
	svcs=$(docker compose --profile '*' config --services 2>/dev/null | sort) && [ -n "$svcs" ] ||
		{ echo "Not done: docker compose config failed; run it in the stack folder."; FAILED=1; return 1; }
	paste -sd' ' <<<"$svcs" | fold -s -w 78
	ask "Service:" || return 1
	SVC=$REPLY
	grep -qxF -- "$SVC" <<<"$svcs" || { echo "Not done: $SVC is not a service of this stack."; return 1; }
}
ask_since() { ask "Since (today, yesterday, -2h, 2026-12-01; Enter: today):" || return 1; SINCE=${REPLY:-today}; }
need_slim() { case $(obs_level) in slim|full) ;; *) echo "Not done: OBSERVABILITY is off, so $1."; FAILED=1; return 1 ;; esac; }
jgrep() { # jgrep SERVICE REGEX: the last 200 lines of SERVICE's container since SINCE matching REGEX
	local p out
	p=$(project); [ -n "$p" ] || { echo "Not done: docker compose config failed; run it in the stack folder."; FAILED=1; return; }
	jsudo
	show "${JS[*]}${JS:+ }journalctl CONTAINER_NAME=$p-$1-1 --since '$SINCE' --no-pager | grep -E '$2' | tail -n 200"
	out=$("${JS[@]}" journalctl CONTAINER_NAME="$p-$1-1" --since "$SINCE" --no-pager -q </dev/null |
		grep -E -- "$2" | tail -n 200; exit "${PIPESTATUS[0]}") || { [ -z "$out" ] || printf '%s\n' "$out"; FAILED=1; return; }
	if [ -n "$out" ]; then printf '%s\n' "$out"; else echo "No such lines since $SINCE."; fi
}
do_log_container() {
	local p
	pick_service || return
	ask_since || return
	p=$(project)
	jsudo
	show "${JS[*]}${JS:+ }journalctl CONTAINER_NAME=$p-$SVC-1 --since '$SINCE' -n 200 --no-pager"
	"${JS[@]}" journalctl CONTAINER_NAME="$p-$SVC-1" --since "$SINCE" -n 200 --no-pager </dev/null 2>&1 || FAILED=1
}
do_log_follow() {
	pick_service || return
	show "docker compose logs -f --tail 20 $SVC   (Ctrl+C stops)"
	docker compose logs -f --tail 20 "$SVC" </dev/null || FAILED=1
}
do_log_chatfail() {
	need_slim "Prosody logs errors only" || return
	ask_since || return
	jgrep prosody 'Failed authentication attempt|Too many failed logins'
}
do_log_accounts() {
	need_slim "Prosody logs errors only" || return
	ask_since || return
	jgrep prosody 'User account created:|Created new account|User removed their account:'
}
do_log_stream() {
	need_slim "the edge writes no connection lines" || return
	ask_since || return
	jgrep edge ': [0-9a-fA-F.:]+ \['
}
do_log_refresh() {
	show "systemctl list-timers --all geo-refresh.timer xmpp-blocklist-refresh.timer"
	systemctl list-timers --all --no-pager geo-refresh.timer xmpp-blocklist-refresh.timer 2>&1 || FAILED=1
	jsudo
	show "${JS[*]}${JS:+ }journalctl -t geo-load -t geo-refresh -t xmpp-blocklist-load -t xmpp-blocklist-refresh -n 50 --no-pager"
	"${JS[@]}" journalctl -t geo-load -t geo-refresh -t xmpp-blocklist-load -t xmpp-blocklist-refresh -n 50 --no-pager </dev/null 2>&1 || FAILED=1
}
do_log_logins() {
	jsudo
	show "${JS[*]}${JS:+ }journalctl -t sshd-session -t sshd -t sudo --since today -n 200 --no-pager"
	"${JS[@]}" journalctl -t sshd-session -t sshd -t sudo --since today -n 200 --no-pager </dev/null 2>&1 || FAILED=1
}
do_log_fail2ban() {
	local f=/var/log/fail2ban.log
	[ -e $f ] || { echo "No $f: fail2ban is not installed here (Oracle servers have it)."; return; }
	if [ -r $f ]; then show "tail -n 50 $f"; tail -n 50 $f || FAILED=1
	else show "sudo tail -n 50 $f"; sudo tail -n 50 $f </dev/null || FAILED=1; fi
}
do_log_goaccess() {
	case $(obs_level) in slim|full) ;; *) echo "Not done: OBSERVABILITY is off, so the edge writes no web lines."; FAILED=1; return ;; esac
	if [ -f deploy/.cache/ssh/id_ed25519 ]; then # on your computer: the server makes it, it lands here
		show "make report"
		echo "Makes the page on the server over SSH, saves it here as goaccess.html, opens it."
		wz_yes_no "Run it?" || { echo "Not done."; return; }
		make report </dev/null || { FAILED=1; return; }
		if command -v xdg-open >/dev/null 2>&1; then nohup xdg-open goaccess.html >/dev/null 2>&1 &
		elif [ "$(uname)" = Darwin ]; then open goaccess.html; fi
		return
	fi
	show "make -s report-html > /var/tmp/goaccess.html"
	wz_yes_no "Run it?" || { echo "Not done."; return; }
	if make -s report-html </dev/null > /var/tmp/goaccess.html.part; then mv /var/tmp/goaccess.html.part /var/tmp/goaccess.html
	else rm -f /var/tmp/goaccess.html.part; FAILED=1; return; fi
	printf '\nWritten: /var/tmp/goaccess.html (on the server).\n'
	printf 'In your browser in one step: on your computer, in the repo folder,\n'
	printf './admin.sh, screen Logs, row "Traffic report".\n'
}
do_log_disk() {
	local d; local -a dirs=()
	jsudo
	show "${JS[*]}${JS:+ }journalctl --disk-usage"
	"${JS[@]}" journalctl --disk-usage </dev/null 2>&1 || FAILED=1
	echo "Journal cap: 10% of the disk, at most 4 GB (journald default); kept for RETENTION."
	for d in victorialogs victoriametrics fluent-bit grafana; do [ -d "data/$d" ] && dirs+=("/data/$d"); done
	if [ ${#dirs[@]} -gt 0 ]; then
		[ "$(obs_level)" = full ] || echo "OBSERVABILITY is not full: these folders are what an earlier full left."
		show "docker run --rm --user 0 -v \"\$PWD/data:/data:ro\" debian:trixie-slim du -sh ${dirs[*]}"
		docker run --rm --user 0 -v "$PWD/data:/data:ro" debian:trixie-slim du -sh "${dirs[@]}" </dev/null 2>&1 || FAILED=1
		echo "Caps: victorialogs 5 GiB, fluent-bit 512 MB buffer, victoriametrics none (RETENTION only)."
	fi
	show "df -h ."
	df -h . || FAILED=1
}
do_log_geoip() {
	show "make geoip"
	make -s geoip </dev/null || FAILED=1
}
do_srv_containers() {
	local out bad stopped
	show "docker compose ps --all"
	out=$(docker compose ps --all --format 'table {{.Service}}\t{{.Status}}' </dev/null 2>&1) || { printf '%s\n' "$out"; FAILED=1; return; }
	printf '%s\n' "$out"
	# Every long-running service restarts unless stopped, so Exited means stopped on purpose
	# (make up stops services a level or profile switched off) or a one-shot like tls-check.
	stopped=$(tail -n +2 <<<"$out" | grep -E '\bExited\b') || true
	bad=$(tail -n +2 <<<"$out" | grep -Ev '\b(Up|Exited)\b' ; tail -n +2 <<<"$out" | grep -E '\bUp\b' | grep -Ei 'unhealthy|restarting|paused') || true
	[ -z "$stopped" ] || printf '\nStopped (switched off in .env, or stopped by hand):\n%s\n' "$stopped"
	if [ -n "$bad" ]; then printf '\n%sNot running or not healthy:%s\n%s\n' "$RED" "$R" "$bad"; FAILED=1
	else printf '\n%sAll %s running containers up.%s\n' "$GRN" "$(tail -n +2 <<<"$out" | grep -Evc '\bExited\b')" "$R"; fi
	if [ "$(sed -n 's/^OBSERVABILITY=//p' .env 2>/dev/null | tail -n 1)" = full ]; then
		show "systemctl list-timers xmpp-geoip.timer"
		systemctl list-timers --all --no-pager xmpp-geoip.timer 2>&1 | head -n 2
		show "systemctl show xmpp-geoip.service -p Result -p ExecMainExitTimestamp"
		systemctl show xmpp-geoip.service -p Result -p ExecMainExitTimestamp 2>&1
		[ "$(systemctl show xmpp-geoip.service -p Result --value 2>/dev/null)" = success ] ||
			{ printf '%sThe last geo refresh failed: sudo journalctl -u xmpp-geoip.service%s\n' "$RED" "$R"; FAILED=1; }
	fi
}
do_srv_shell() {
	show "prosodyctl shell   (type help; quit with Ctrl+D)"
	docker compose exec prosody prosodyctl shell
}

run_row() { # run_row ID
	local rc
	printf '\n%s%s%s\n' "$B" "${CRUMB[$1]}" "$R"
	trap : INT
	(
		trap - INT
		"do_$1"
		if [ "$FAILED" = 1 ] && [ -n "${FAILS[$1]:-}" ]; then
			printf '%sIf it failed: %s%s\n' "$YEL" "${FAILS[$1]}" "$R"
		fi
	)
	rc=$?
	trap - INT
	[ -t 0 ] && stty echo
	[ $rc -gt 128 ] && printf '\n%sStopped (Ctrl+C).%s\n' "$YEL" "$R"
	if [ -t 0 ]; then printf '\n%sPress Enter to go back.%s ' "$DIM" "$R"; read -r _ || exit 0; fi
}

domain_ok() {
	local cur
	cur=$(sed -n 's/^DOMAIN=//p' .env 2>/dev/null | tail -n 1)
	if [ -z "$cur" ]; then
		echo "No DOMAIN in .env yet: open Setup and enter one (./admin.sh setup)."
		return 1
	fi
	if [ "$cur" != "$D" ]; then
		echo "The DOMAIN in .env is now $cur, not $D. Restart ./admin.sh so every row uses it."
		return 1
	fi
	return 0
}

restart_if_domain_changed() {
	local cur
	cur=$(sed -n 's/^DOMAIN=//p' .env 2>/dev/null | tail -n 1)
	if [ -n "$cur" ] && [ "$cur" != "$D" ]; then
		printf '%sStarting the menu with %s.%s\n' "$DIM" "$cur" "$R"
		[ "${ADMIN_SETUP_CREATED:-0}" = 1 ] && [ -n "${WZ_STATUS:-}" ] && rm -rf "$WZ_STATUS"
		unset ADMIN_SETUP_STATUS
		exec "$SELF"
	fi
}

screen() { # screen SCREEN: its list until Back
	local id
	while :; do
		if [ "$USE_FZF" = 1 ]; then
			[ -t 1 ] && printf '\e[H\e[2J'
			id=$(choose_fzf "$1"); case $? in 1) return 0 ;; 2) continue ;; esac
		else
			id=$(choose_line "$1"); case $? in 1) return 0 ;; 2) continue ;; 3) exit 0 ;; esac
			[ -n "$id" ] || continue
		fi
		[ "$USE_FZF" = 1 ] && printf '\e[H\e[2J'
		case $id in
		s_setup|setup_*|about) ;;
		*) domain_ok || continue ;;
		esac
		case $id in
		s_setup) screen "$id"; restart_if_domain_changed ;;
		s_*) screen "$id" ;;
		*) run_row "$id" ;;
		esac
	done
}

[ "$USE_FZF" = 0 ] && [ -t 0 ] && ! command -v fzf >/dev/null 2>&1 &&
	printf '%sfzf is not installed: numbered lists (make deploy installs it).%s\n' "$YEL" "$R"
if [ "${S_START:-}" = s_setup ]; then
	screen s_setup
	restart_if_domain_changed
	screen main
else
	screen main
fi
