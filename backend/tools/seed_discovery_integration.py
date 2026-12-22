"""Seed representative Discovery data for INT-DISC-01 integration testing.

Dry-run by default: prints how many documents would be written and writes
nothing.

    python tools/seed_discovery_integration.py

To actually write, the target project must be named explicitly, match
FIREBASE_PROJECT_ID, and look non-production (a whole test/dev/demo/staging
token in its id), unless a local Firestore emulator (localhost host:port)
is targeted. A --customer-firebase-uid that already maps to another
account is refused, and cleanup only deletes mappings pointing at the
seeded customer:

    FIREBASE_PROJECT_ID=<project>-test python tools/seed_discovery_integration.py \
        --apply --confirm-project <project>-test

Add --cleanup with --apply to delete exactly the int-disc-seed- namespace.
Add --customer-firebase-uid <uid> to map a real test Firebase user to the
seeded customer account so the local-LAN app journey can sign in as them.

Credentials come from the environment (GOOGLE_APPLICATION_CREDENTIALS or
FIRESTORE_EMULATOR_HOST for a local emulator); never pass secrets on the
command line. Never run this against a production project.
"""

from __future__ import annotations

import argparse
import os
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

from alkhedma_backend.modules.discovery.seed import (  # noqa: E402
    SeedGuardError,
    apply_seed,
    validate_seed_target,
)

def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--apply",
        action="store_true",
        help="write the seed (default is a read-only dry run)",
    )
    parser.add_argument(
        "--cleanup",
        action="store_true",
        help="with --apply, delete the int-disc-seed- namespace instead",
    )
    parser.add_argument(
        "--confirm-project",
        help="project id that must match FIREBASE_PROJECT_ID when --apply is used",
    )
    parser.add_argument(
        "--customer-firebase-uid",
        help="map this test Firebase UID to the seeded customer account",
    )
    args = parser.parse_args(argv)

    project_id = os.environ.get("FIREBASE_PROJECT_ID")
    if not args.apply:
        # Dry-run writes nothing and needs no credentials or project.
        stats = apply_seed(
            None,
            apply=False,
            cleanup=args.cleanup,
            customer_firebase_uid=args.customer_firebase_uid,
        )
        print(f"DRY RUN (nothing written): {stats}")
        return 0
    try:
        validate_seed_target(
            project_id,
            args.confirm_project,
            emulator_host=os.environ.get("FIRESTORE_EMULATOR_HOST"),
        )
    except SeedGuardError as error:
        parser.error(str(error))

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

    try:
        stats = apply_seed(
            db,
            apply=True,
            cleanup=args.cleanup,
            customer_firebase_uid=args.customer_firebase_uid,
        )
    except SeedGuardError as error:
        parser.error(str(error))
    if args.cleanup:
        mode = "CLEANUP"
    else:
        mode = "APPLY"
    print(f"{mode}: {stats}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
