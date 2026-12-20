"""Backfill Discovery name-search tokens on existing projection entries.

Dry-run by default: prints how many entries would change and writes nothing.

    python tools/backfill_discovery_name_prefixes.py

To actually write, the target project must be named explicitly and match
FIREBASE_PROJECT_ID, so the tool cannot silently run against the wrong
project:

    FIREBASE_PROJECT_ID=<project> python tools/backfill_discovery_name_prefixes.py \
        --apply --confirm-project <project>

Credentials come from the environment (GOOGLE_APPLICATION_CREDENTIALS or
FIRESTORE_EMULATOR_HOST for a local emulator); never pass secrets on the
command line. Run it once after the any-word search change deploys; new and
updated providers get fresh tokens from their owning module automatically.
"""

from __future__ import annotations

import argparse
import os
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

from alkhedma_backend.modules.discovery.backfill import (  # noqa: E402
    backfill_name_search_prefixes,
)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--apply",
        action="store_true",
        help="write refreshed tokens (default is a read-only dry run)",
    )
    parser.add_argument(
        "--confirm-project",
        help="project id that must match FIREBASE_PROJECT_ID when --apply is used",
    )
    args = parser.parse_args(argv)

    project_id = os.environ.get("FIREBASE_PROJECT_ID")
    if args.apply:
        if not project_id or args.confirm_project != project_id:
            parser.error(
                "--apply requires --confirm-project matching FIREBASE_PROJECT_ID"
            )

    import firebase_admin
    from firebase_admin import firestore

    if not firebase_admin._apps:
        options = {"projectId": project_id} if project_id else None
        credential = None
        if os.environ.get("FIRESTORE_EMULATOR_HOST"):
            from firebase_admin import credentials
            from google.auth.credentials import AnonymousCredentials

            class _AnonymousEmulatorCredential(credentials.Base):
                def get_credential(self):
                    return AnonymousCredentials()

            credential = _AnonymousEmulatorCredential()
        firebase_admin.initialize_app(credential=credential, options=options)
    db = firestore.client()

    stats = backfill_name_search_prefixes(db, apply=args.apply)
    mode = "APPLY" if args.apply else "DRY RUN (nothing written)"
    print(f"{mode}: {stats}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
