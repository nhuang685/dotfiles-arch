"""Save a user-scoped enterprise Wi-Fi profile from one JSON line on stdin."""

import json
import os
from pathlib import Path
import pwd
import sys
import uuid

import gi

gi.require_version("NM", "1.0")
from gi.repository import Gio, GLib, NM


def certificate_path(value, label):
    path = Path(value).expanduser()
    if not path.is_absolute() or not path.is_file() or not os.access(path, os.R_OK):
        raise ValueError(f"Choose a readable file for {label}.")
    return str(path)


def build_profile(fields, username):
    ssid = fields["ssid"].encode()
    method = fields["method"]
    if not 1 <= len(ssid) <= 32 or not fields["ssid"].strip() or b"\0" in ssid:
        raise ValueError("The Wi-Fi name must contain 1–32 bytes.")
    if not fields["identity"] or not fields["domain"]:
        raise ValueError("Enter the identity and authentication server domain from your institution.")
    if method not in ("peap", "ttls", "tls") or (fields["suiteB"] and method != "tls"):
        raise ValueError("Choose a supported EAP method.")

    profile = NM.SimpleConnection.new()
    connection = NM.SettingConnection.new()
    connection.props.id = fields["ssid"]
    connection.props.uuid = str(uuid.uuid5(uuid.NAMESPACE_OID, f"quickshell:{username}:{fields['ssid']}"))
    connection.props.type = "802-11-wireless"
    connection.add_permission("user", username, None)
    profile.add_setting(connection)

    wireless = NM.SettingWireless.new()
    wireless.props.ssid = GLib.Bytes.new(ssid)
    wireless.props.mode = "infrastructure"
    profile.add_setting(wireless)

    security = NM.SettingWirelessSecurity.new()
    security.props.key_mgmt = "wpa-eap-suite-b-192" if fields["suiteB"] else "wpa-eap"
    profile.add_setting(security)

    eap = NM.Setting8021x.new()
    eap.add_eap_method(method)
    eap.props.identity = fields["identity"]
    eap.props.domain_suffix_match = fields["domain"]
    scheme = NM.Setting8021xCKScheme.PATH
    cert_format = NM.Setting8021xCKFormat.UNKNOWN
    ca = certificate_path(fields["ca"], "the CA certificate")
    try:
        eap.set_ca_cert(ca, scheme, cert_format)
    except GLib.Error:
        raise ValueError("NetworkManager could not read the CA certificate.") from None

    if method == "tls":
        key = certificate_path(fields["privateKey"], "the private key")
        try:
            eap.set_private_key(key, fields["keyPassword"], scheme, cert_format)
            if eap.get_private_key_format() != NM.Setting8021xCKFormat.PKCS12:
                cert = certificate_path(fields["clientCert"], "the client certificate")
                eap.set_client_cert(cert, scheme, cert_format)
        except GLib.Error:
            raise ValueError("Check the client certificate, private key, and key password.") from None
    else:
        if not fields["password"]:
            raise ValueError("Enter the Wi-Fi password.")
        if fields["anonymousIdentity"]:
            eap.props.anonymous_identity = fields["anonymousIdentity"]
        eap.props.password = fields["password"]
        inner = fields["inner"]
        if method == "ttls" and inner in ("eap-mschapv2", "eap-gtc", "eap-md5"):
            eap.props.phase2_autheap = inner.removeprefix("eap-")
        elif inner in (("mschapv2", "gtc", "md5") if method == "peap" else ("pap", "chap", "mschap", "mschapv2")):
            eap.props.phase2_auth = inner
        else:
            raise ValueError("Choose a supported inner authentication method.")
        if method == "peap" and fields["peapVersion"] in ("0", "1"):
            eap.props.phase1_peapver = fields["peapVersion"]

    profile.add_setting(eap)
    profile.normalize()
    profile.verify()
    return profile


def save_profile(profile):
    client = NM.Client.new(None)
    if not client.get_nm_running():
        raise ValueError("NetworkManager is unavailable.")
    ssid = profile.get_setting_wireless().get_ssid()
    for existing in client.get_connections():
        wireless = existing.get_setting_wireless()
        if wireless and wireless.get_ssid() and wireless.get_ssid().equal(ssid) and existing.get_setting_802_1x():
            raise ValueError("An enterprise profile for this SSID already exists. Open Edit profiles to update it.")

    loop = GLib.MainLoop()
    cancellable = Gio.Cancellable()
    error = None

    def finish(source, result):
        nonlocal error
        try:
            source.add_connection_finish(result)
        except GLib.Error:
            error = "NetworkManager rejected the profile. Check your settings and permissions in Edit profiles."
        finally:
            loop.quit()

    def timeout():
        cancellable.cancel()
        return GLib.SOURCE_REMOVE

    timer = GLib.timeout_add_seconds(30, timeout)
    client.add_connection_async(profile, True, cancellable, finish)
    loop.run()
    if not cancellable.is_cancelled():
        GLib.source_remove(timer)
    if error:
        raise ValueError(error)


def main():
    try:
        fields = json.loads(sys.stdin.readline())
        username = pwd.getpwuid(os.getuid()).pw_name
        save_profile(build_profile(fields, username))
    except (KeyError, TypeError, json.JSONDecodeError):
        print("The enterprise Wi-Fi form could not be read.", file=sys.stderr)
        return 1
    except ValueError as exc:
        print(exc, file=sys.stderr)
        return 1
    except GLib.Error:
        print("NetworkManager could not validate or save the profile.", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
