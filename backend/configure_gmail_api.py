"""Local-only Google authorization. Never sends email or accesses a database."""
import argparse
import json
import os
from pathlib import Path
import sys

from google.auth.transport.requests import AuthorizedSession
from google_auth_oauthlib.flow import InstalledAppFlow

SCOPES = ['https://www.googleapis.com/auth/gmail.send', 'openid',
          'https://www.googleapis.com/auth/userinfo.email']


def load_client(path):
    config = json.loads(Path(path).read_text(encoding='utf-8-sig'))
    client = config.get('installed', {})
    if (not client.get('client_id') or not client.get('client_secret')
            or client.get('auth_uri') != 'https://accounts.google.com/o/oauth2/auth'
            or client.get('token_uri') != 'https://oauth2.googleapis.com/token'):
        raise ValueError('Use the original Google Desktop app client JSON.')
    return config


def verified_sender(credentials, expected):
    with AuthorizedSession(credentials, refresh_timeout=15) as session:
        response = session.get('https://openidconnect.googleapis.com/v1/userinfo',
                               timeout=15, allow_redirects=False)
        try:
            if response.status_code != 200:
                raise ValueError('Could not verify the authorized Google account.')
            identity = response.json()
            if (identity.get('email_verified') is not True
                    or identity.get('email', '').casefold() != expected.casefold()):
                raise ValueError('You authorized a different Google account. No settings were saved.')
        finally:
            response.close()
    return expected


def save_env(path, values):
    # New file only, excluded by the project's existing .env.* gitignore rule.
    # Never overwrite an existing refresh token or modify the database .env.
    for value in values.values():
        if not value or any(char in value for char in '\r\n\x00'):
            raise ValueError('Invalid credential value; settings were not saved.')
    fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    with os.fdopen(fd, 'w', encoding='utf-8', newline='\n') as handle:
        for key, value in values.items():
            handle.write(f'{key}={value}\n')


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--client', required=True, help='Path to downloaded Google Desktop OAuth JSON')
    parser.add_argument('--sender', default='optiq.helpdesk@gmail.com')
    args = parser.parse_args(argv)
    folder = Path(__file__).resolve().parent
    output = folder / '.env.gmail-api'
    if output.exists():
        print('The private .env.gmail-api file already exists. Keep its working token. To reauthorize, move it to a secure location first.')
        return 1
    if not (folder / 'manage.py').exists():
        print('Place this helper beside backend/manage.py.')
        return 1
    print('Authorize ONLY the helpdesk Google account. No email will be sent by this setup.')
    print('If Google OAuth is in Testing, the refresh token expires after seven days.')
    try:
        config = load_client(args.client)
        flow = InstalledAppFlow.from_client_config(config, SCOPES, autogenerate_code_verifier=True)
        credentials = flow.run_local_server(
            host='127.0.0.1', port=0, open_browser=True,
            authorization_prompt_message='Opening Google authorization in your browser...',
            success_message='Authorization received. You can close this tab and return to the terminal.',
            timeout_seconds=180, prompt='consent', login_hint=args.sender,
            access_type='offline',
        )
        if not credentials.refresh_token or not credentials.has_scopes(SCOPES):
            raise ValueError('Google did not grant the required offline send permission.')
        sender = verified_sender(credentials, args.sender)
        save_env(output, {
            'EMAIL_BACKEND': 'accounts.gmail_backend.EmailBackend',
            'GMAIL_API_CLIENT_ID': config['installed']['client_id'],
            'GMAIL_API_CLIENT_SECRET': config['installed']['client_secret'],
            'GMAIL_API_REFRESH_TOKEN': credentials.refresh_token,
            'GMAIL_API_SENDER': sender,
            'DEFAULT_FROM_EMAIL': sender,
        })
    except Exception:
        # OAuth exceptions may include authorization codes or other secrets.
        print('Setup did not complete. Check the Desktop client, API/scopes, test user, account selected, internet access and file permissions. No credential values were printed.')
        return 1
    print('Saved private settings to backend/.env.gmail-api. Do not upload, commit or share this file.')
    print('Copy its six entries into Render backend Environment. For local use, merge those entries into .env without duplicate keys.')
    print('This helper did not change .env or send email. Check the guide for the explicit email test command.')
    return 0


if __name__ == '__main__':
    try:
        sys.exit(main())
    except (KeyboardInterrupt, EOFError):
        print('\nAuthorization cancelled; no email sent.')
        sys.exit(1)
