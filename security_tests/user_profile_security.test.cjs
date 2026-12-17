const { before, after, test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require('@firebase/rules-unit-testing');

const {
  doc,
  collection,
  getDoc,
  getDocs,
  setDoc,
  updateDoc,
  deleteDoc,
  serverTimestamp,
  Timestamp,
} = require('firebase/firestore');

const PROJECT_ID = 'demo-dinego';

let testEnv;
let customerDb;
let otherCustomerDb;
let unverifiedDb;
let adminDb;
let unverifiedAdminDb;

const customerId = 'customer_001';
const otherCustomerId = 'customer_002';
const adminId = 'admin_001';
const restaurantId = 'restaurant_001';

const createdAt = Timestamp.fromMillis(1700000000000);

const customerData = {
  fullName: 'Test Customer',
  email: 'customer@example.com',
  createdAt,
};

const otherCustomerData = {
  fullName: 'Second Customer',
  email: 'second@example.com',
  createdAt,
  role: 'customer',
};

const adminData = {
  fullName: 'Test Administrator',
  email: 'admin@example.com',
  createdAt,
  role: 'admin',
};

const restaurantData = {
  name: 'DineGo Security Test Restaurant',
  description: 'Restaurant used for security testing.',
  category: 'Sri Lankan',
  address: 'Colombo, Sri Lanka',
  latitude: 6.9271,
  longitude: 79.8612,
  rating: 0,
  reviewCount: 0,
  imageUrl: '',
  isActive: true,
  openingTime: '08:00',
  closingTime: '22:00',
  phoneNumber: '',
  whatsappNumber: '',
  email: '',
  websiteUrl: '',
};

// Create an authenticated test connection.
function authenticatedDb(uid, email, verified = true, claims = {}) {
  return testEnv.authenticatedContext(uid, {
    ...claims,
    email,
    email_verified: verified,
  }).firestore();
}

// Generate valid registration data.
function registrationData(email) {
  return {
    fullName: 'New Test Customer',
    email,
    createdAt: serverTimestamp(),
  };
}

// Initialize the local security testing environment.
before(async () => {
  const rules = fs.readFileSync(
    path.join(__dirname, 'firestore.rules'),
    'utf8',
  );

  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: {
      host: '127.0.0.1',
      port: 8080,
      rules,
    },
  });

  await testEnv.clearFirestore();

  // Seed test records using a privileged emulator context.
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();

    await setDoc(
      doc(db, 'users', customerId),
      customerData,
    );

    await setDoc(
      doc(db, 'users', otherCustomerId),
      otherCustomerData,
    );

    await setDoc(
      doc(db, 'users', adminId),
      adminData,
    );

    await setDoc(
      doc(db, 'restaurants', restaurantId),
      restaurantData,
    );
  });

  customerDb = authenticatedDb(
    customerId,
    customerData.email,
  );

  otherCustomerDb = authenticatedDb(
    otherCustomerId,
    otherCustomerData.email,
  );

  unverifiedDb = authenticatedDb(
    customerId,
    customerData.email,
    false,
  );

  adminDb = authenticatedDb(
    adminId,
    adminData.email,
  );

  unverifiedAdminDb = authenticatedDb(
    adminId,
    adminData.email,
    false,
  );
});

// Release test connections.
after(async () => {
  if (testEnv) {
    await testEnv.cleanup();
  }
});

// ==============================================
// USER PROFILE READ SECURITY
// ==============================================

test('Verified customer can read own profile', async () => {
  const snapshot = await assertSucceeds(
    getDoc(doc(customerDb, 'users', customerId)),
  );

  assert.equal(snapshot.exists(), true);
  assert.equal(snapshot.data().email, customerData.email);
});

test('Unverified customer can read own profile', async () => {
  const snapshot = await assertSucceeds(
    getDoc(doc(unverifiedDb, 'users', customerId)),
  );

  assert.equal(snapshot.exists(), true);
});

test('Customer cannot read another customer profile', async () => {
  await assertFails(
    getDoc(doc(customerDb, 'users', otherCustomerId)),
  );
});

test('Administrator cannot read another user profile', async () => {
  await assertFails(
    getDoc(doc(adminDb, 'users', customerId)),
  );
});

test('Customer cannot list all user profiles', async () => {
  await assertFails(
    getDocs(collection(customerDb, 'users')),
  );
});

test('Administrator cannot list all user profiles', async () => {
  await assertFails(
    getDocs(collection(adminDb, 'users')),
  );
});

// ==============================================
// USER PROFILE CREATION SECURITY
// ==============================================

test('Verified user can create own valid profile', async () => {
  const uid = 'registration_verified';
  const email = 'verified@example.com';

  const db = authenticatedDb(uid, email);

  await assertSucceeds(
    setDoc(
      doc(db, 'users', uid),
      registrationData(email),
    ),
  );

  const snapshot = await assertSucceeds(
    getDoc(doc(db, 'users', uid)),
  );

  assert.equal(snapshot.exists(), true);
  assert.equal(snapshot.data().role, undefined);
});

test('Unverified user can create own valid profile', async () => {
  const uid = 'registration_unverified';
  const email = 'unverified@example.com';

  const db = authenticatedDb(uid, email, false);

  await assertSucceeds(
    setDoc(
      doc(db, 'users', uid),
      registrationData(email),
    ),
  );
});

test('Customer cannot create a profile for another user', async () => {
  await assertFails(
    setDoc(
      doc(customerDb, 'users', 'unauthorized_user'),
      registrationData(customerData.email),
    ),
  );
});

const invalidRegistrations = [
  {
    name: 'admin role',
    modify: (data) => ({ ...data, role: 'admin' }),
  },
  {
    name: 'explicit customer role',
    modify: (data) => ({ ...data, role: 'customer' }),
  },
  {
    name: 'incorrect email',
    modify: (data) => ({
      ...data,
      email: 'incorrect@example.com',
    }),
  },
  {
    name: 'invalid creation timestamp',
    modify: (data) => ({
      ...data,
      createdAt,
    }),
  },
  {
    name: 'invalid full name',
    modify: (data) => ({
      ...data,
      fullName: 'A',
    }),
  },
  {
    name: 'unauthorized additional field',
    modify: (data) => ({
      ...data,
      isAdmin: true,
    }),
  },
  {
    name: 'missing full name',
    modify: (data) => {
      delete data.fullName;
      return data;
    },
  },
];

invalidRegistrations.forEach((item, index) => {
  test(`Reject profile creation with ${item.name}`, async () => {
    const uid = `invalid_registration_${index}`;
    const email = `${uid}@example.com`;

    const db = authenticatedDb(uid, email);

    const data = item.modify(
      registrationData(email),
    );

    await assertFails(
      setDoc(doc(db, 'users', uid), data),
    );
  });
});

// ==============================================
// USER PROFILE UPDATE SECURITY
// ==============================================

test('Verified customer can update own full name', async () => {
  const reference = doc(
    customerDb,
    'users',
    customerId,
  );

  await assertSucceeds(
    updateDoc(reference, {
      fullName: 'Updated Test Customer',
    }),
  );

  const snapshot = await getDoc(reference);

  assert.equal(
    snapshot.data().fullName,
    'Updated Test Customer',
  );
});

test('Unverified customer cannot update own profile', async () => {
  await assertFails(
    updateDoc(
      doc(unverifiedDb, 'users', customerId),
      {
        fullName: 'Unauthorized Name',
      },
    ),
  );
});

test('Customer cannot update another user profile', async () => {
  await assertFails(
    updateDoc(
      doc(customerDb, 'users', otherCustomerId),
      {
        fullName: 'Unauthorized Update',
      },
    ),
  );
});

test('Administrator cannot update another user profile', async () => {
  await assertFails(
    updateDoc(
      doc(adminDb, 'users', customerId),
      {
        fullName: 'Administrator Update',
      },
    ),
  );
});

const invalidNames = [
  '',
  'A',
  '   ',
  'A'.repeat(51),
  '  Invalid Name  ',
];

invalidNames.forEach((name, index) => {
  test(`Reject invalid full name ${index + 1}`, async () => {
    await assertFails(
      updateDoc(
        doc(customerDb, 'users', customerId),
        {
          fullName: name,
        },
      ),
    );
  });
});

test('Customer cannot set an email different from auth email', async () => {
  await assertFails(
    updateDoc(
      doc(customerDb, 'users', customerId),
      {
        email: 'unauthorized@example.com',
      },
    ),
  );
});

test('Customer cannot modify profile creation timestamp', async () => {
  await assertFails(
    updateDoc(
      doc(customerDb, 'users', customerId),
      {
        createdAt: serverTimestamp(),
      },
    ),
  );
});

test('Customer cannot add unauthorized profile fields', async () => {
  await assertFails(
    updateDoc(
      doc(customerDb, 'users', customerId),
      {
        permissions: ['admin'],
      },
    ),
  );
});

test('Verified customer can synchronize changed authentication email', async () => {
  const newEmail = 'updated@example.com';

  const db = authenticatedDb(
    customerId,
    newEmail,
  );

  const reference = doc(db, 'users', customerId);

  await assertSucceeds(
    updateDoc(reference, {
      email: newEmail,
    }),
  );

  const snapshot = await getDoc(reference);

  assert.equal(snapshot.data().email, newEmail);

  // Restore the original email for subsequent tests.
  await assertSucceeds(
    updateDoc(
      doc(customerDb, 'users', customerId),
      {
        email: customerData.email,
      },
    ),
  );
});

// ==============================================
// USER PROFILE DELETION SECURITY
// ==============================================

test('Customer cannot delete own profile', async () => {
  await assertFails(
    deleteDoc(doc(customerDb, 'users', customerId)),
  );
});

test('Administrator cannot delete another user profile', async () => {
  await assertFails(
    deleteDoc(doc(adminDb, 'users', customerId)),
  );
});

// ==============================================
// ADMIN ROLE SECURITY
// ==============================================

test('Customer cannot assign an admin role to own profile', async () => {
  await assertFails(
    updateDoc(
      doc(customerDb, 'users', customerId),
      {
        role: 'admin',
      },
    ),
  );
});

test('Existing customer role cannot be changed to admin', async () => {
  await assertFails(
    updateDoc(
      doc(otherCustomerDb, 'users', otherCustomerId),
      {
        role: 'admin',
      },
    ),
  );
});

test('Administrator cannot change own role through client SDK', async () => {
  await assertFails(
    updateDoc(
      doc(adminDb, 'users', adminId),
      {
        role: 'customer',
      },
    ),
  );
});

test('Administrator cannot promote another customer through client SDK', async () => {
  await assertFails(
    updateDoc(
      doc(adminDb, 'users', customerId),
      {
        role: 'admin',
      },
    ),
  );
});

test('Customer cannot modify restaurant information', async () => {
  await assertFails(
    updateDoc(
      doc(customerDb, 'restaurants', restaurantId),
      {
        name: 'Unauthorized Restaurant Name',
      },
    ),
  );
});

test('Unverified administrator cannot manage restaurants', async () => {
  await assertFails(
    updateDoc(
      doc(unverifiedAdminDb, 'restaurants', restaurantId),
      {
        name: 'Unverified Administrator Update',
      },
    ),
  );
});

test('Admin token claim alone does not grant administrator privileges', async () => {
  const db = authenticatedDb(
    customerId,
    customerData.email,
    true,
    {
      role: 'admin',
      admin: true,
    },
  );

  await assertFails(
    updateDoc(
      doc(db, 'restaurants', restaurantId),
      {
        name: 'Unauthorized Claim Update',
      },
    ),
  );
});

test('User without a profile cannot obtain administrator privileges', async () => {
  const db = authenticatedDb(
    'missing_profile',
    'missing@example.com',
    true,
    {
      role: 'admin',
      admin: true,
    },
  );

  await assertFails(
    updateDoc(
      doc(db, 'restaurants', restaurantId),
      {
        name: 'Unauthorized Profile Update',
      },
    ),
  );
});

test('Verified administrator can update restaurant information', async () => {
  const reference = doc(
    adminDb,
    'restaurants',
    restaurantId,
  );

  await assertSucceeds(
    updateDoc(reference, {
      name: 'Updated Security Test Restaurant',
    }),
  );

  const snapshot = await getDoc(reference);

  assert.equal(
    snapshot.data().name,
    'Updated Security Test Restaurant',
  );
});

test('Revoked administrator immediately loses database write privileges', async () => {
  // Simulate role revocation by a trusted backend.
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await updateDoc(
      doc(context.firestore(), 'users', adminId),
      {
        role: 'customer',
      },
    );
  });

  try {
    await assertFails(
      updateDoc(
        doc(adminDb, 'restaurants', restaurantId),
        {
          name: 'Revoked Administrator Update',
        },
      ),
    );
  } finally {
    // Restore the administrator role in the emulator.
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await updateDoc(
        doc(context.firestore(), 'users', adminId),
        {
          role: 'admin',
        },
      );
    });
  }
});