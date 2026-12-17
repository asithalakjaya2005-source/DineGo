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
  query,
  where,
  getDocFromServer,
  getDocsFromServer,
  setDoc,
  updateDoc,
  deleteDoc,
  serverTimestamp,
  Timestamp,
} = require('firebase/firestore');

const PROJECT_ID = 'demo-dinego';

const customerId = 'customer_001';
const otherCustomerId = 'customer_002';
const adminId = 'admin_001';

const restaurantId = 'restaurant_001';
const inactiveRestaurantId = 'restaurant_002';
const secondRestaurantId = 'restaurant_003';
const thirdRestaurantId = 'restaurant_004';

const createdAt = Timestamp.fromMillis(1700000000000);

let testEnv;
let customerDb;
let otherCustomerDb;
let adminDb;
let unverifiedDb;
let unverifiedAdminDb;

// Generate restaurant test data.
function restaurantData(overrides = {}) {
  return {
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
    ...overrides,
  };
}

// Generate delivery method test data.
function deliveryData(overrides = {}) {
  return {
    name: 'Standard Home Delivery',
    description: 'Fast and reliable food delivery.',
    deliveryFee: 350.50,
    estimatedTime: '25-35 minutes',
    contactNumber: '0712345678',
    orderUrl: 'https://example.com/delivery',
    isAvailable: true,
    ...overrides,
  };
}

// Generate review creation data.
function reviewData(
  uid = customerId,
  parentId = restaurantId,
  authorName = 'Test Customer',
  overrides = {},
) {
  return {
    restaurantId: parentId,
    userId: uid,
    authorName,
    rating: 5,
    comment: 'Excellent food and service.',
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
    ...overrides,
  };
}

// Generate favourite restaurant data.
function favoriteData(parentId, overrides = {}) {
  return {
    restaurantId: parentId,
    createdAt: serverTimestamp(),
    ...overrides,
  };
}

// Delivery method document reference.
function deliveryRef(
  db,
  methodId = 'delivery_001',
  parentId = restaurantId,
) {
  return doc(
    db,
    'restaurants',
    parentId,
    'deliveryMethods',
    methodId,
  );
}

// Delivery methods collection reference.
function deliveryCollection(
  db,
  parentId = restaurantId,
) {
  return collection(
    db,
    'restaurants',
    parentId,
    'deliveryMethods',
  );
}

// Review document reference.
function reviewRef(
  db,
  uid = customerId,
  parentId = restaurantId,
) {
  return doc(
    db,
    'restaurants',
    parentId,
    'reviews',
    uid,
  );
}

// Review collection reference.
function reviewCollection(
  db,
  parentId = restaurantId,
) {
  return collection(
    db,
    'restaurants',
    parentId,
    'reviews',
  );
}

// Favourite document reference.
function favoriteRef(
  db,
  uid = customerId,
  parentId = restaurantId,
) {
  return doc(
    db,
    'users',
    uid,
    'favorites',
    parentId,
  );
}

// Favourite collection reference.
function favoriteCollection(
  db,
  uid = customerId,
) {
  return collection(
    db,
    'users',
    uid,
    'favorites',
  );
}

// Register an allowed operation test.
function allow(name, operation) {
  test(name, async () => {
    await assertSucceeds(operation());
  });
}

// Register a denied operation test.
function deny(name, operation) {
  test(name, async () => {
    await assertFails(operation());
  });
}

// Create an authenticated emulator connection.
function authenticatedDb(uid, email, verified = true) {
  return testEnv.authenticatedContext(uid, {
    email,
    email_verified: verified,
  }).firestore();
}

// Initialize the isolated Firestore test environment.
before(async () => {
  const rules = fs.readFileSync(
    path.join(__dirname, 'firestore.rules'),
    'utf8',
  );

  assert.ok(
    rules.includes('match /deliveryMethods/'),
    'Delivery Methods security rules are missing.',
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

  // Seed controlled test records.
  await testEnv.withSecurityRulesDisabled(
    async (context) => {
      const db = context.firestore();

      await setDoc(doc(db, 'users', customerId), {
        fullName: 'Test Customer',
        email: 'customer@example.com',
        createdAt,
      });

      await setDoc(doc(db, 'users', otherCustomerId), {
        fullName: 'Second Customer',
        email: 'second@example.com',
        createdAt,
      });

      await setDoc(doc(db, 'users', adminId), {
        fullName: 'Test Administrator',
        email: 'admin@example.com',
        createdAt,
        role: 'admin',
      });

      await setDoc(
        doc(db, 'restaurants', restaurantId),
        restaurantData(),
      );

      await setDoc(
        doc(db, 'restaurants', inactiveRestaurantId),
        restaurantData({
          name: 'Inactive Test Restaurant',
          isActive: false,
        }),
      );

      await setDoc(
        doc(db, 'restaurants', secondRestaurantId),
        restaurantData({
          name: 'Second Test Restaurant',
        }),
      );

      await setDoc(
        doc(db, 'restaurants', thirdRestaurantId),
        restaurantData({
          name: 'Third Test Restaurant',
        }),
      );

      await setDoc(
        deliveryRef(db),
        deliveryData(),
      );

      await setDoc(
        deliveryRef(db, 'delivery_unavailable'),
        deliveryData({
          name: 'Unavailable Express Delivery',
          isAvailable: false,
        }),
      );

      await setDoc(
        deliveryRef(
          db,
          'delivery_001',
          inactiveRestaurantId,
        ),
        deliveryData(),
      );

      await setDoc(
        reviewRef(db),
        reviewData(
          customerId,
          restaurantId,
          'Test Customer',
          {
            createdAt,
            updatedAt: createdAt,
          },
        ),
      );

      await setDoc(
        reviewRef(
          db,
          customerId,
          inactiveRestaurantId,
        ),
        reviewData(
          customerId,
          inactiveRestaurantId,
          'Test Customer',
          {
            createdAt,
            updatedAt: createdAt,
          },
        ),
      );

      await setDoc(
        favoriteRef(db),
        {
          restaurantId,
          createdAt,
        },
      );
    },
  );

  customerDb = authenticatedDb(
    customerId,
    'customer@example.com',
  );

  otherCustomerDb = authenticatedDb(
    otherCustomerId,
    'second@example.com',
  );

  adminDb = authenticatedDb(
    adminId,
    'admin@example.com',
  );

  unverifiedDb = authenticatedDb(
    customerId,
    'customer@example.com',
    false,
  );

  unverifiedAdminDb = authenticatedDb(
    adminId,
    'admin@example.com',
    false,
  );
});

after(async () => {
  if (testEnv) {
    await testEnv.cleanup();
  }
});

// ==============================================
// DELIVERY METHOD READ SECURITY
// ==============================================

allow(
  'Delivery: Customer can read available method',
  () => getDocFromServer(deliveryRef(customerDb)),
);

test(
  'Delivery: Customer can query available methods',
  async () => {
    const snapshot = await assertSucceeds(
      getDocsFromServer(
        query(
          deliveryCollection(customerDb),
          where('isAvailable', '==', true),
        ),
      ),
    );

    assert.equal(snapshot.empty, false);

    assert.ok(
      snapshot.docs.every(
        (item) => item.data().isAvailable === true,
      ),
    );
  },
);

deny(
  'Delivery: Customer cannot read unavailable method',
  () => getDocFromServer(
    deliveryRef(customerDb, 'delivery_unavailable'),
  ),
);

deny(
  'Delivery: Customer cannot query all delivery methods',
  () => getDocsFromServer(
    deliveryCollection(customerDb),
  ),
);

deny(
  'Delivery: Customer cannot read inactive restaurant delivery',
  () => getDocFromServer(
    deliveryRef(
      customerDb,
      'delivery_001',
      inactiveRestaurantId,
    ),
  ),
);

deny(
  'Delivery: Customer cannot query inactive restaurant methods',
  () => getDocsFromServer(
    query(
      deliveryCollection(
        customerDb,
        inactiveRestaurantId,
      ),
      where('isAvailable', '==', true),
    ),
  ),
);

allow(
  'Delivery: Administrator can read unavailable method',
  () => getDocFromServer(
    deliveryRef(adminDb, 'delivery_unavailable'),
  ),
);

allow(
  'Delivery: Administrator can list inactive restaurant methods',
  () => getDocsFromServer(
    deliveryCollection(
      adminDb,
      inactiveRestaurantId,
    ),
  ),
);

deny(
  'Delivery: Unverified customer cannot read methods',
  () => getDocFromServer(
    deliveryRef(unverifiedDb),
  ),
);

deny(
  'Delivery: Unverified administrator cannot read methods',
  () => getDocFromServer(
    deliveryRef(unverifiedAdminDb),
  ),
);

// ==============================================
// DELIVERY METHOD CREATION SECURITY
// ==============================================

allow(
  'Delivery: Administrator can create valid method',
  () => setDoc(
    deliveryRef(adminDb, 'delivery_new'),
    deliveryData({
      name: 'Express Delivery',
    }),
  ),
);

deny(
  'Delivery: Customer cannot create method',
  () => setDoc(
    deliveryRef(customerDb, 'customer_delivery'),
    deliveryData(),
  ),
);

deny(
  'Delivery: Unverified administrator cannot create method',
  () => setDoc(
    deliveryRef(
      unverifiedAdminDb,
      'unverified_delivery',
    ),
    deliveryData(),
  ),
);

deny(
  'Delivery: Administrator cannot create method in missing restaurant',
  () => setDoc(
    deliveryRef(
      adminDb,
      'delivery_new',
      'missing_restaurant',
    ),
    deliveryData(),
  ),
);

const invalidDeliveryMethods = [
  {
    name: 'invalid name',
    data: { name: '' },
  },
  {
    name: 'invalid description',
    data: { description: '' },
  },
  {
    name: 'negative delivery fee',
    data: { deliveryFee: -100 },
  },
  {
    name: 'excessive decimal precision',
    data: { deliveryFee: 250.555 },
  },
  {
    name: 'fee exceeding maximum',
    data: { deliveryFee: 100001 },
  },
  {
    name: 'invalid contact number',
    data: { contactNumber: '123' },
  },
  {
    name: 'invalid order URL',
    data: { orderUrl: 'ftp://example.com' },
  },
  {
    name: 'invalid estimated time length',
    data: {
      estimatedTime: 'A'.repeat(101),
    },
  },
  {
    name: 'invalid availability type',
    data: { isAvailable: 'true' },
  },
  {
    name: 'unauthorized additional field',
    data: { ownerId: adminId },
  },
];

invalidDeliveryMethods.forEach((item, index) => {
  deny(
    `Delivery: Reject creation with ${item.name}`,
    () => setDoc(
      deliveryRef(
        adminDb,
        `invalid_delivery_${index}`,
      ),
      deliveryData(item.data),
    ),
  );
});

// ==============================================
// DELIVERY UPDATE AND DELETE SECURITY
// ==============================================

allow(
  'Delivery: Administrator can update method details',
  () => updateDoc(
    deliveryRef(adminDb),
    {
      name: 'Premium Home Delivery',
      estimatedTime: '20-30 minutes',
    },
  ),
);

allow(
  'Delivery: Administrator can update fee to zero',
  () => updateDoc(
    deliveryRef(adminDb),
    {
      deliveryFee: 0,
    },
  ),
);

test(
  'Delivery: Customer loses access when administrator disables method',
  async () => {
    await assertSucceeds(
      updateDoc(
        deliveryRef(adminDb),
        {
          isAvailable: false,
        },
      ),
    );

    try {
      await assertFails(
        getDocFromServer(
          deliveryRef(customerDb),
        ),
      );

      await assertSucceeds(
        getDocFromServer(
          deliveryRef(adminDb),
        ),
      );
    } finally {
      await assertSucceeds(
        updateDoc(
          deliveryRef(adminDb),
          {
            isAvailable: true,
          },
        ),
      );
    }

    await assertSucceeds(
      getDocFromServer(
        deliveryRef(customerDb),
      ),
    );
  },
);

deny(
  'Delivery: Customer cannot edit method details',
  () => updateDoc(
    deliveryRef(customerDb),
    {
      name: 'Unauthorized Update',
    },
  ),
);

deny(
  'Delivery: Customer cannot change delivery fee',
  () => updateDoc(
    deliveryRef(customerDb),
    {
      deliveryFee: 1,
    },
  ),
);

deny(
  'Delivery: Customer cannot change availability',
  () => updateDoc(
    deliveryRef(customerDb),
    {
      isAvailable: false,
    },
  ),
);

deny(
  'Delivery: Administrator cannot save invalid fee',
  () => updateDoc(
    deliveryRef(adminDb),
    {
      deliveryFee: -50,
    },
  ),
);

deny(
  'Delivery: Reject combined details and availability update',
  () => updateDoc(
    deliveryRef(adminDb),
    {
      name: 'Combined Update',
      isAvailable: false,
    },
  ),
);

deny(
  'Delivery: Administrator cannot permanently delete method',
  () => deleteDoc(deliveryRef(adminDb)),
);

deny(
  'Delivery: Customer cannot delete method',
  () => deleteDoc(deliveryRef(customerDb)),
);

// ==============================================
// RESTAURANT REVIEW READ SECURITY
// ==============================================

allow(
  'Review: Verified customer can read review',
  () => getDocFromServer(
    reviewRef(customerDb),
  ),
);

allow(
  'Review: Verified customer can list restaurant reviews',
  () => getDocsFromServer(
    reviewCollection(customerDb),
  ),
);

deny(
  'Review: Customer cannot read inactive restaurant reviews',
  () => getDocFromServer(
    reviewRef(
      customerDb,
      customerId,
      inactiveRestaurantId,
    ),
  ),
);

deny(
  'Review: Unverified customer cannot read reviews',
  () => getDocFromServer(
    reviewRef(unverifiedDb),
  ),
);

// ==============================================
// REVIEW CREATION SECURITY
// ==============================================

allow(
  'Review: Verified customer can create own review',
  () => setDoc(
    reviewRef(
      otherCustomerDb,
      otherCustomerId,
    ),
    reviewData(
      otherCustomerId,
      restaurantId,
      'Second Customer',
    ),
  ),
);

deny(
  'Review: Unverified customer cannot create review',
  () => setDoc(
    reviewRef(
      unverifiedDb,
      customerId,
      secondRestaurantId,
    ),
    reviewData(
      customerId,
      secondRestaurantId,
    ),
  ),
);

deny(
  'Review: Customer cannot impersonate another user',
  () => setDoc(
    reviewRef(
      customerDb,
      otherCustomerId,
      secondRestaurantId,
    ),
    reviewData(
      otherCustomerId,
      secondRestaurantId,
      'Second Customer',
    ),
  ),
);

deny(
  'Review: Customer cannot review inactive restaurant',
  () => setDoc(
    reviewRef(
      otherCustomerDb,
      otherCustomerId,
      inactiveRestaurantId,
    ),
    reviewData(
      otherCustomerId,
      inactiveRestaurantId,
      'Second Customer',
    ),
  ),
);

const invalidReviews = [
  {
    name: 'rating below minimum',
    data: { rating: 0 },
  },
  {
    name: 'rating above maximum',
    data: { rating: 6 },
  },
  {
    name: 'decimal rating',
    data: { rating: 4.5 },
  },
  {
    name: 'empty comment',
    data: { comment: '' },
  },
  {
    name: 'forged author name',
    data: { authorName: 'Fake Customer' },
  },
  {
    name: 'invalid creation timestamp',
    data: { createdAt },
  },
  {
    name: 'incorrect restaurant ID',
    data: { restaurantId: thirdRestaurantId },
  },
  {
    name: 'unauthorized additional field',
    data: { approved: true },
  },
];

invalidReviews.forEach((item) => {
  deny(
    `Review: Reject creation with ${item.name}`,
    () => setDoc(
      reviewRef(
        customerDb,
        customerId,
        secondRestaurantId,
      ),
      reviewData(
        customerId,
        secondRestaurantId,
        'Test Customer',
        item.data,
      ),
    ),
  );
});

// ==============================================
// REVIEW UPDATE AND DELETE SECURITY
// ==============================================

allow(
  'Review: Customer can update own rating and comment',
  () => updateDoc(
    reviewRef(customerDb),
    {
      rating: 4,
      comment: 'Very good restaurant.',
      updatedAt: serverTimestamp(),
    },
  ),
);

deny(
  'Review: Customer cannot update another customer review',
  () => updateDoc(
    reviewRef(otherCustomerDb),
    {
      rating: 1,
      updatedAt: serverTimestamp(),
    },
  ),
);

deny(
  'Review: Administrator cannot modify another customer review',
  () => updateDoc(
    reviewRef(adminDb),
    {
      rating: 1,
      updatedAt: serverTimestamp(),
    },
  ),
);

deny(
  'Review: Customer cannot change review author',
  () => updateDoc(
    reviewRef(customerDb),
    {
      authorName: 'Unauthorized Author',
      updatedAt: serverTimestamp(),
    },
  ),
);

deny(
  'Review: Customer cannot update to invalid rating',
  () => updateDoc(
    reviewRef(customerDb),
    {
      rating: 10,
      updatedAt: serverTimestamp(),
    },
  ),
);

deny(
  'Review: Customer cannot supply invalid update timestamp',
  () => updateDoc(
    reviewRef(customerDb),
    {
      rating: 3,
      updatedAt: createdAt,
    },
  ),
);

deny(
  'Review: Customer cannot delete another customer review',
  () => deleteDoc(
    reviewRef(otherCustomerDb),
  ),
);

deny(
  'Review: Administrator cannot delete another customer review',
  () => deleteDoc(
    reviewRef(adminDb),
  ),
);

test(
  'Review: Customer can delete own review',
  async () => {
    const reference = reviewRef(customerDb);

    await assertSucceeds(
      deleteDoc(reference),
    );

    const snapshot = await assertSucceeds(
      getDocFromServer(reference),
    );

    assert.equal(snapshot.exists(), false);
  },
);

// ==============================================
// FAVOURITE RESTAURANT READ SECURITY
// ==============================================

allow(
  'Favorite: Customer can read own favourite',
  () => getDocFromServer(
    favoriteRef(customerDb),
  ),
);

allow(
  'Favorite: Customer can list own favourites',
  () => getDocsFromServer(
    favoriteCollection(customerDb),
  ),
);

deny(
  'Favorite: Customer cannot read another user favourite',
  () => getDocFromServer(
    favoriteRef(otherCustomerDb),
  ),
);

deny(
  'Favorite: Administrator cannot read customer favourite',
  () => getDocFromServer(
    favoriteRef(adminDb),
  ),
);

deny(
  'Favorite: Customer cannot list another user favourites',
  () => getDocsFromServer(
    favoriteCollection(otherCustomerDb),
  ),
);

deny(
  'Favorite: Unverified customer cannot read favourites',
  () => getDocFromServer(
    favoriteRef(unverifiedDb),
  ),
);

// ==============================================
// FAVOURITE CREATION SECURITY
// ==============================================

allow(
  'Favorite: Customer can save an active restaurant',
  () => setDoc(
    favoriteRef(
      customerDb,
      customerId,
      secondRestaurantId,
    ),
    favoriteData(secondRestaurantId),
  ),
);

deny(
  'Favorite: Customer cannot save inactive restaurant',
  () => setDoc(
    favoriteRef(
      customerDb,
      customerId,
      inactiveRestaurantId,
    ),
    favoriteData(inactiveRestaurantId),
  ),
);

deny(
  'Favorite: Customer cannot save missing restaurant',
  () => setDoc(
    favoriteRef(
      customerDb,
      customerId,
      'missing_restaurant',
    ),
    favoriteData('missing_restaurant'),
  ),
);

deny(
  'Favorite: Customer cannot create another user favourite',
  () => setDoc(
    favoriteRef(
      customerDb,
      otherCustomerId,
      secondRestaurantId,
    ),
    favoriteData(secondRestaurantId),
  ),
);

deny(
  'Favorite: Unverified customer cannot create favourite',
  () => setDoc(
    favoriteRef(
      unverifiedDb,
      customerId,
      thirdRestaurantId,
    ),
    favoriteData(thirdRestaurantId),
  ),
);

deny(
  'Favorite: Reject incorrect restaurant identifier',
  () => setDoc(
    favoriteRef(
      customerDb,
      customerId,
      thirdRestaurantId,
    ),
    favoriteData(secondRestaurantId),
  ),
);

deny(
  'Favorite: Reject invalid creation timestamp',
  () => setDoc(
    favoriteRef(
      customerDb,
      customerId,
      thirdRestaurantId,
    ),
    favoriteData(
      thirdRestaurantId,
      { createdAt },
    ),
  ),
);

deny(
  'Favorite: Reject unauthorized additional field',
  () => setDoc(
    favoriteRef(
      customerDb,
      customerId,
      thirdRestaurantId,
    ),
    favoriteData(
      thirdRestaurantId,
      {
        isAdmin: true,
      },
    ),
  ),
);

// ==============================================
// FAVOURITE UPDATE AND DELETE SECURITY
// ==============================================

deny(
  'Favorite: Customer cannot modify existing favourite',
  () => updateDoc(
    favoriteRef(customerDb),
    {
      createdAt: serverTimestamp(),
    },
  ),
);

deny(
  'Favorite: Customer cannot delete another user favourite',
  () => deleteDoc(
    favoriteRef(otherCustomerDb),
  ),
);

deny(
  'Favorite: Administrator cannot delete customer favourite',
  () => deleteDoc(
    favoriteRef(adminDb),
  ),
);

test(
  'Favorite: Customer can remove own favourite',
  async () => {
    const reference = favoriteRef(customerDb);

    await assertSucceeds(
      deleteDoc(reference),
    );

    const snapshot = await assertSucceeds(
      getDocFromServer(reference),
    );

    assert.equal(snapshot.exists(), false);
  },
);