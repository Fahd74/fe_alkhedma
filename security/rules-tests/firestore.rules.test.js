import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import { after, before, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  limit,
  query,
  setDoc,
  updateDoc,
  where,
} from 'firebase/firestore';

const projectId = 'demo-sh-sec-01';
const activeStatuses = [
  'Pending',
  'Clarification',
  'Accepted',
  'On The Way',
  'In Progress',
  'Completed',
  'Cancelled',
  'Rejected',
];
const customerActiveStatuses = [
  'Pending',
  'Clarification',
  'Accepted',
  'On The Way',
  'In Progress',
];
const terminalStatuses = ['Completed', 'Cancelled', 'Rejected'];
let testEnvironment;

const rulesPath = fileURLToPath(new URL('../../firestore.rules', import.meta.url));

before(async () => {
  const rules = await readFile(rulesPath, 'utf8');
  testEnvironment = await initializeTestEnvironment({
    projectId,
    firestore: { rules },
  });

  await testEnvironment.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    const documents = [
      ['firebaseUidMappings/customer-uid', { accountId: 'customer-a' }],
      ['firebaseUidMappings/other-customer-uid', { accountId: 'customer-b' }],
      ['firebaseUidMappings/provider-uid', { accountId: 'provider-a' }],
      ['firebaseUidMappings/other-provider-uid', { accountId: 'provider-b' }],
      ['firebaseUidMappings/pending-provider-uid', { accountId: 'provider-pending' }],
      ['firebaseUidMappings/wrong-role-uid', { accountId: 'admin-a' }],
      ['firebaseUidMappings/mismatched-uid', { accountId: 'mismatched-a' }],
      ['userAccounts/customer-a', {
        accountId: 'customer-a', firebaseUid: 'customer-uid', role: 'customer', status: 'active',
      }],
      ['userAccounts/customer-b', {
        accountId: 'customer-b', firebaseUid: 'other-customer-uid', role: 'customer', status: 'active',
      }],
      ['userAccounts/provider-a', {
        accountId: 'provider-a', firebaseUid: 'provider-uid', role: 'provider', status: 'active',
      }],
      ['userAccounts/provider-b', {
        accountId: 'provider-b', firebaseUid: 'other-provider-uid', role: 'provider', status: 'active',
      }],
      ['userAccounts/provider-pending', {
        accountId: 'provider-pending', firebaseUid: 'pending-provider-uid', role: 'provider', status: 'pendingVerification',
      }],
      ['userAccounts/admin-a', {
        accountId: 'admin-a', firebaseUid: 'wrong-role-uid', role: 'admin', status: 'active',
      }],
      ['userAccounts/mismatched-a', {
        accountId: 'mismatched-a', firebaseUid: 'different-uid', role: 'provider', status: 'active',
      }],
      ['bookingChats/booking-accepted-a', { bookingId: 'booking-accepted-a' }],
      ['bookingChats/booking-terminal-a', { bookingId: 'booking-terminal-a' }],
      ['providerDiscoveryEntries/provider-a_gov-cairo', {
        providerId: 'provider-a',
        governorateId: 'gov-cairo',
        serviceCategoryId: 'cat-plumbing',
        providerName: 'Test Provider',
        nameSearchPrefixes: ['test'],
        startingPricePiastres: 30000,
        averageRating: 0,
        reviewCount: 0,
        hasReviews: false,
      }],
      ['providerDiscoveryEntries/provider-b_gov-cairo', {
        providerId: 'provider-b',
        governorateId: 'gov-cairo',
        serviceCategoryId: 'cat-plumbing',
        providerName: 'Other Provider',
        nameSearchPrefixes: ['other'],
        startingPricePiastres: 30000,
        averageRating: 0,
        reviewCount: 0,
        hasReviews: false,
        phoneNumber: '01000000000',
      }],
      ['bookings/booking-pending-a', {
        bookingId: 'booking-pending-a',
        customerAccountId: 'customer-a',
        providerAccountId: 'provider-a',
        participantAccountIds: ['customer-a', 'provider-a'],
        status: 'Pending',
        serviceAddress: {
          governorateId: 'gov-cairo',
          cityArea: 'Nasr City',
          street: 'Private test address',
          buildingNumber: '10',
          floorApartment: '3',
        },
      }],
      ['bookings/booking-completed-a', {
        bookingId: 'booking-completed-a',
        customerAccountId: 'customer-a',
        providerAccountId: 'provider-a',
        participantAccountIds: ['customer-a', 'provider-a'],
        status: 'Completed',
        serviceAddress: {
          governorateId: 'gov-cairo',
          cityArea: 'Nasr City',
          street: 'Private test address',
          buildingNumber: '10',
          floorApartment: '3',
        },
      }],
      ['bookings/booking-other-provider', {
        bookingId: 'booking-other-provider',
        customerAccountId: 'customer-a',
        providerAccountId: 'provider-b',
        participantAccountIds: ['customer-a', 'provider-b'],
        status: 'Pending',
      }],
      ['bookings/booking-unknown-status', {
        bookingId: 'booking-unknown-status',
        customerAccountId: 'customer-a',
        providerAccountId: 'provider-a',
        participantAccountIds: ['customer-a', 'provider-a'],
        status: 'Expired',
      }],
      ['bookings/booking-other-customer', {
        bookingId: 'booking-other-customer',
        customerAccountId: 'customer-b',
        providerAccountId: 'provider-b',
        participantAccountIds: ['customer-b', 'provider-b'],
        status: 'Pending',
        serviceAddress: { street: 'Another private test address' },
      }],
      ['bookings/booking-accepted-a', {
        bookingId: 'booking-accepted-a',
        customerAccountId: 'customer-a',
        providerAccountId: 'provider-a',
        participantAccountIds: ['customer-a', 'provider-a'],
        status: 'Accepted',
      }],
      ['bookings/booking-terminal-a', {
        bookingId: 'booking-terminal-a',
        customerAccountId: 'customer-a',
        providerAccountId: 'provider-a',
        participantAccountIds: ['customer-a', 'provider-a'],
        status: 'Completed',
      }],
      ['bookings/booking-preaccepted-a', {
        bookingId: 'booking-preaccepted-a',
        customerAccountId: 'customer-a',
        providerAccountId: 'provider-a',
        participantAccountIds: ['customer-a', 'provider-a'],
        status: 'Clarification',
      }],
      ['bookings/booking-accepted-b', {
        bookingId: 'booking-accepted-b',
        customerAccountId: 'customer-a',
        providerAccountId: 'provider-b',
        participantAccountIds: ['customer-a', 'provider-b'],
        status: 'Accepted',
      }],
      ['bookings/booking-cancelled-before-chat', {
        bookingId: 'booking-cancelled-before-chat',
        customerAccountId: 'customer-a',
        providerAccountId: 'provider-a',
        participantAccountIds: ['customer-a', 'provider-a'],
        status: 'Cancelled',
      }],
      ['bookings/booking-rejected-a', {
        bookingId: 'booking-rejected-a',
        customerAccountId: 'customer-a',
        providerAccountId: 'provider-a',
        participantAccountIds: ['customer-a', 'provider-a'],
        status: 'Rejected',
      }],
      ['bookingChats/booking-rejected-a', { bookingId: 'booking-rejected-a' }],
      ['bookingChats/booking-accepted-a/messages/message-readable', {
        messageId: 'message-readable', senderRole: 'customer', text: 'hello', createdAt: new Date(),
      }],
      ['bookingChats/booking-accepted-a/messages/message-private-field', {
        messageId: 'message-private-field', senderRole: 'provider', text: 'hello', createdAt: new Date(),
        senderAccountId: 'provider-a',
      }],
      ['bookingChats/booking-terminal-a/messages/message-terminal', {
        messageId: 'message-terminal', senderRole: 'provider', text: 'complete', createdAt: new Date(),
      }],
      ['bookingChats/booking-accepted-a/messages/message-too-long', {
        messageId: 'message-too-long',
        senderRole: 'customer',
        text: 'x'.repeat(1001),
        createdAt: new Date(),
      }],
      ['bookingChats/booking-preaccepted-a/messages/message-too-early', {
        messageId: 'message-too-early', senderRole: 'customer', text: 'hello', createdAt: new Date(),
      }],
      ['bookingChats/booking-accepted-b/messages/message-other-provider', {
        messageId: 'message-other-provider', senderRole: 'provider', text: 'secret', createdAt: new Date(),
      }],
      ['bookingChats/booking-pending-a/messages/message-1', {
        messageId: 'message-1', senderRole: 'customer', text: 'hello', createdAt: new Date(),
      }],
      ['bookingChats/booking-cancelled-before-chat/messages/message-1', {
        messageId: 'message-1', senderRole: 'customer', text: 'hello', createdAt: new Date(),
      }],
      ['bookingChats/booking-rejected-a/messages/message-1', {
        messageId: 'message-1', senderRole: 'customer', text: 'hello', createdAt: new Date(),
      }],
    ];

    await Promise.all(documents.map(([path, data]) => setDoc(doc(db, path), data)));
  });
});

after(async () => {
  await testEnvironment?.cleanup();
});

function client(uid) {
  return testEnvironment.authenticatedContext(uid).firestore();
}

test('active Customer and Provider can read card-only Discovery documents', async () => {
  await assertSucceeds(getDoc(doc(client('customer-uid'), 'providerDiscoveryEntries/provider-a_gov-cairo')));
  await assertSucceeds(getDoc(doc(client('provider-uid'), 'providerDiscoveryEntries/provider-a_gov-cairo')));
});

test('unauthenticated, unmapped, pending, mismatched, and unsupported accounts cannot read Discovery', async () => {
  await assertFails(getDoc(doc(testEnvironment.unauthenticatedContext().firestore(), 'providerDiscoveryEntries/provider-a_gov-cairo')));
  await assertFails(getDoc(doc(client('missing-mapping-uid'), 'providerDiscoveryEntries/provider-a_gov-cairo')));
  await assertFails(getDoc(doc(client('pending-provider-uid'), 'providerDiscoveryEntries/provider-a_gov-cairo')));
  await assertFails(getDoc(doc(client('wrong-role-uid'), 'providerDiscoveryEntries/provider-a_gov-cairo')));
  await assertFails(getDoc(doc(client('mismatched-uid'), 'providerDiscoveryEntries/provider-a_gov-cairo')));
});

test('Discovery documents containing fields outside the card projection are denied', async () => {
  await assertFails(getDoc(doc(client('customer-uid'), 'providerDiscoveryEntries/provider-b_gov-cairo')));
});

test('client writes to Discovery and Booking are denied', async () => {
  const db = client('provider-uid');
  await assertFails(updateDoc(doc(db, 'providerDiscoveryEntries/provider-a_gov-cairo'), { providerName: 'Tampered' }));
  await assertFails(setDoc(doc(db, 'providerDiscoveryEntries/client-created'), { providerName: 'Tampered' }));
  await assertFails(updateDoc(doc(db, 'bookings/booking-pending-a'), { status: 'Accepted' }));
  await assertFails(setDoc(doc(db, 'bookings/client-created'), {
    bookingId: 'client-created', customerAccountId: 'customer-a', providerAccountId: 'provider-a',
    participantAccountIds: ['customer-a', 'provider-a'], status: 'Accepted',
  }));
  await assertFails(deleteDoc(doc(db, 'bookings/booking-pending-a')));
  await assertFails(updateDoc(doc(db, 'userAccounts/customer-a'), { role: 'provider' }));
  await assertFails(
    setDoc(doc(db, 'customerProfiles/customer-a'), { customerAccountId: 'customer-a' }),
  );
  await assertFails(
    setDoc(doc(db, 'providerProfiles/provider-a'), { providerAccountId: 'provider-a' }),
  );
  await assertFails(setDoc(doc(db, 'bookingChats/booking-accepted-a/messages/client-created'), {
    messageId: 'client-created', senderRole: 'provider', text: 'forged', createdAt: new Date(),
  }));
  await assertFails(updateDoc(doc(db, 'bookingChats/booking-accepted-a/messages/message-readable'), {
    text: 'tampered',
  }));
  await assertFails(deleteDoc(doc(db, 'bookingChats/booking-accepted-a/messages/message-readable')));
});

test('Customer can read only own Booking documents, including the complete address', async () => {
  const db = client('customer-uid');
  const own = await assertSucceeds(getDoc(doc(db, 'bookings/booking-pending-a')));
  assert.deepEqual(own.data().serviceAddress, {
    governorateId: 'gov-cairo',
    cityArea: 'Nasr City',
    street: 'Private test address',
    buildingNumber: '10',
    floorApartment: '3',
  });
  await assertSucceeds(getDoc(doc(db, 'bookings/booking-completed-a')));
  await assertFails(getDoc(doc(db, 'bookings/booking-other-customer')));
  await assertFails(getDoc(doc(db, 'bookings/booking-unknown-status')));
  await assertFails(
    getDoc(doc(testEnvironment.unauthenticatedContext().firestore(), 'bookings/booking-pending-a')),
  );
  await assertFails(getDoc(doc(client('pending-provider-uid'), 'bookings/booking-pending-a')));
  await assertFails(getDoc(doc(client('wrong-role-uid'), 'bookings/booking-pending-a')));
  await assertFails(getDoc(doc(client('mismatched-uid'), 'bookings/booking-pending-a')));
});

test('Provider can read only own Booking documents with known persisted statuses', async () => {
  const db = client('provider-uid');
  const own = await assertSucceeds(getDoc(doc(db, 'bookings/booking-pending-a')));
  assert.equal(own.data().serviceAddress.street, 'Private test address');
  await assertSucceeds(getDoc(doc(db, 'bookings/booking-completed-a')));
  await assertFails(getDoc(doc(db, 'bookings/booking-other-provider')));
  await assertFails(getDoc(doc(db, 'bookings/booking-unknown-status')));
});

test('Customer Booking lists require the caller ownership and approved status constraints', async () => {
  const db = client('customer-uid');
  const active = query(
    collection(db, 'bookings'),
    where('customerAccountId', '==', 'customer-a'),
    where('status', 'in', customerActiveStatuses),
    limit(10),
  );
  const activeResult = await assertSucceeds(getDocs(active));
  assert.deepEqual(activeResult.docs.map((snapshot) => snapshot.id).sort(), [
    'booking-accepted-a',
    'booking-accepted-b',
    'booking-other-provider',
    'booking-pending-a',
    'booking-preaccepted-a',
  ]);

  const history = query(
    collection(db, 'bookings'),
    where('customerAccountId', '==', 'customer-a'),
    where('status', 'in', terminalStatuses),
    limit(10),
  );
  const historyResult = await assertSucceeds(getDocs(history));
  assert.deepEqual(historyResult.docs.map((snapshot) => snapshot.id).sort(), [
    'booking-cancelled-before-chat',
    'booking-completed-a',
    'booking-rejected-a',
    'booking-terminal-a',
  ]);

  const wrongOwner = query(
    collection(db, 'bookings'),
    where('customerAccountId', '==', 'customer-b'),
    where('status', 'in', customerActiveStatuses),
    limit(10),
  );
  await assertFails(getDocs(wrongOwner));
  await assertFails(getDocs(collection(db, 'bookings')));
});

test('Provider Booking list requires the caller ownership and approved status constraints', async () => {
  const db = client('provider-uid');
  const allowed = query(
    collection(db, 'bookings'),
    where('providerAccountId', '==', 'provider-a'),
    where('status', 'in', activeStatuses),
    limit(10),
  );
  const result = await assertSucceeds(getDocs(allowed));
  assert.deepEqual(result.docs.map((snapshot) => snapshot.id).sort(), [
    'booking-accepted-a',
    'booking-cancelled-before-chat',
    'booking-completed-a',
    'booking-pending-a',
    'booking-preaccepted-a',
    'booking-rejected-a',
    'booking-terminal-a',
  ]);
  const wrongOwner = query(
    collection(db, 'bookings'),
    where('providerAccountId', '==', 'provider-b'),
    where('status', 'in', activeStatuses),
    limit(10),
  );
  await assertFails(getDocs(wrongOwner));
  await assertFails(getDocs(collection(db, 'bookings')));
});

test('Customer cannot read other accounts, profiles, or unlisted resources', async () => {
  const customerDb = client('customer-uid');
  await assertFails(getDoc(doc(customerDb, 'userAccounts/customer-a')));
  await assertFails(getDoc(doc(customerDb, 'firebaseUidMappings/customer-uid')));
  await assertFails(getDoc(doc(customerDb, 'customerProfiles/customer-a')));
  await assertFails(getDoc(doc(customerDb, 'reviews/booking-pending-a')));
});

test('Chat reads require a participant, an SRS-readable Booking state and a safe message projection', async () => {
  const customerDb = client('customer-uid');
  const providerDb = client('provider-uid');
  const otherProviderDb = client('other-provider-uid');

  await assertSucceeds(getDoc(doc(customerDb, 'bookingChats/booking-accepted-a/messages/message-readable')));
  await assertSucceeds(getDoc(doc(providerDb, 'bookingChats/booking-accepted-a/messages/message-readable')));
  await assertSucceeds(getDoc(doc(customerDb, 'bookingChats/booking-terminal-a/messages/message-terminal')));
  await assertSucceeds(getDoc(doc(customerDb, 'bookingChats/booking-rejected-a/messages/message-1')));
  await assertSucceeds(getDoc(doc(providerDb, 'bookingChats/booking-rejected-a/messages/message-1')));
  await assertFails(getDoc(doc(customerDb, 'bookingChats/booking-preaccepted-a/messages/message-too-early')));
  await assertFails(getDoc(doc(customerDb, 'bookingChats/booking-cancelled-before-chat/messages/message-1')));
  await assertFails(getDoc(doc(otherProviderDb, 'bookingChats/booking-rejected-a/messages/message-1')));
  await assertFails(getDoc(doc(otherProviderDb, 'bookingChats/booking-accepted-a/messages/message-readable')));
  await assertFails(
    getDoc(
      doc(
        testEnvironment.unauthenticatedContext().firestore(),
        'bookingChats/booking-accepted-a/messages/message-readable',
      ),
    ),
  );
  await assertFails(
    getDoc(doc(client('pending-provider-uid'), 'bookingChats/booking-accepted-a/messages/message-readable')),
  );
  await assertFails(
    getDoc(doc(client('wrong-role-uid'), 'bookingChats/booking-accepted-a/messages/message-readable')),
  );
  await assertFails(
    getDoc(doc(client('mismatched-uid'), 'bookingChats/booking-accepted-a/messages/message-readable')),
  );
  await assertFails(getDoc(doc(providerDb, 'bookingChats/booking-accepted-a/messages/message-private-field')));
  await assertFails(getDoc(doc(customerDb, 'bookingChats/booking-accepted-a/messages/message-too-long')));
  await assertFails(getDoc(doc(customerDb, 'bookingChats/booking-accepted-a')));
  await assertFails(
    setDoc(doc(customerDb, 'bookingChats/booking-rejected-a/messages/message-new'), {
      messageId: 'message-new',
      senderRole: 'customer',
      text: 'لا يمكن الإرسال بعد الرفض',
      createdAt: new Date(),
    }),
  );
});

// The approved Flutter read path is a participant listener, which is a `list`
// query. `list` is authorized by participant identity and Booking state only,
// because Firestore cannot prove a per-document projection guard for a
// collection query; the exact message shape stays enforced on `get` and by the
// Backend writer.
test('Chat list reads stay participant-scoped and unavailable before acceptance', async () => {
  const customerDb = client('customer-uid');
  const providerDb = client('provider-uid');
  const otherProviderDb = client('other-provider-uid');

  await assertFails(getDocs(query(collection(otherProviderDb, 'bookingChats/booking-accepted-a/messages'), limit(10))));
  await assertFails(getDocs(query(collection(customerDb, 'bookingChats/booking-preaccepted-a/messages'), limit(10))));
  await assertFails(getDocs(query(collection(customerDb, 'bookingChats/booking-cancelled-before-chat/messages'), limit(10))));
  const rejected = await assertSucceeds(
    getDocs(query(collection(customerDb, 'bookingChats/booking-rejected-a/messages'), limit(10))),
  );
  assert.deepEqual(rejected.docs.map((snapshot) => snapshot.id), ['message-1']);
  const providerRejected = await assertSucceeds(
    getDocs(query(collection(providerDb, 'bookingChats/booking-rejected-a/messages'), limit(10))),
  );
  assert.deepEqual(providerRejected.docs.map((snapshot) => snapshot.id), ['message-1']);

  const terminal = await assertSucceeds(
    getDocs(query(collection(customerDb, 'bookingChats/booking-terminal-a/messages'), limit(10))),
  );
  assert.deepEqual(terminal.docs.map((snapshot) => snapshot.id), ['message-terminal']);
});
