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
  Timestamp,
} = require('firebase/firestore');

const PROJECT_ID = 'demo-dinego';

const restaurantId = 'restaurant_001';
const inactiveRestaurantId = 'restaurant_002';

let testEnv;
let adminDb;
let customerDb;
let unverifiedDb;
let unverifiedAdminDb;

// Generate valid restaurant data.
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

// Generate valid food menu data.
function menuData(overrides = {}) {
  return {
    name: 'Chicken Fried Rice',
    description: 'Freshly prepared chicken fried rice.',
    category: 'Main Course',
    price: 850,
    imageUrl: '',
    isAvailable: true,
    ...overrides,
  };
}

// Restaurant document reference.
function restaurantRef(db, id = restaurantId) {
  return doc(db, 'restaurants', id);
}

// Food menu document reference.
function menuRef(
  db,
  itemId = 'menu_001',
  parentId = restaurantId,
) {
  return doc(
    db,
    'restaurants',
    parentId,
    'menuItems',
    itemId,
  );
}

// Food menu collection reference.
function menuCollection(db, parentId = restaurantId) {
  return collection(
    db,
    'restaurants',
    parentId,
    'menuItems',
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

// Initialize the isolated Firestore emulator.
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

  const createdAt = Timestamp.fromMillis(
    1700000000000,
  );

  await testEnv.withSecurityRulesDisabled(
    async (context) => {
      const db = context.firestore();

      await setDoc(doc(db, 'users', 'admin_001'), {
        fullName: 'Test Administrator',
        email: 'admin@example.com',
        createdAt,
        role: 'admin',
      });

      await setDoc(doc(db, 'users', 'customer_001'), {
        fullName: 'Test Customer',
        email: 'customer@example.com',
        createdAt,
      });

      await setDoc(
        restaurantRef(db),
        restaurantData(),
      );

      await setDoc(
        restaurantRef(db, inactiveRestaurantId),
        restaurantData({
          name: 'Inactive Test Restaurant',
          isActive: false,
        }),
      );

      await setDoc(
        menuRef(db),
        menuData(),
      );

      await setDoc(
        menuRef(db, 'menu_unavailable'),
        menuData({
          name: 'Unavailable Food Item',
          isAvailable: false,
        }),
      );

      await setDoc(
        menuRef(db, 'menu_001', inactiveRestaurantId),
        menuData(),
      );
    },
  );

  adminDb = testEnv.authenticatedContext(
    'admin_001',
    {
      email: 'admin@example.com',
      email_verified: true,
    },
  ).firestore();

  customerDb = testEnv.authenticatedContext(
    'customer_001',
    {
      email: 'customer@example.com',
      email_verified: true,
    },
  ).firestore();

  unverifiedDb = testEnv.authenticatedContext(
    'customer_001',
    {
      email: 'customer@example.com',
      email_verified: false,
    },
  ).firestore();

  unverifiedAdminDb = testEnv.authenticatedContext(
    'admin_001',
    {
      email: 'admin@example.com',
      email_verified: false,
    },
  ).firestore();
});

after(async () => {
  if (testEnv) {
    await testEnv.cleanup();
  }
});

// ==============================================
// RESTAURANT READ SECURITY
// ==============================================

allow(
  'Restaurant: Verified customer can read active restaurant',
  () => getDocFromServer(restaurantRef(customerDb)),
);

allow(
  'Restaurant: Verified customer can read inactive restaurant document',
  () => getDocFromServer(
    restaurantRef(customerDb, inactiveRestaurantId),
  ),
);

allow(
  'Restaurant: Verified customer can list restaurants',
  () => getDocsFromServer(
    collection(customerDb, 'restaurants'),
  ),
);

deny(
  'Restaurant: Unverified customer cannot read restaurant',
  () => getDocFromServer(restaurantRef(unverifiedDb)),
);

deny(
  'Restaurant: Unverified customer cannot list restaurants',
  () => getDocsFromServer(
    collection(unverifiedDb, 'restaurants'),
  ),
);

// ==============================================
// RESTAURANT CREATION SECURITY
// ==============================================

allow(
  'Restaurant: Administrator can create valid restaurant',
  () => setDoc(
    restaurantRef(adminDb, 'restaurant_new'),
    restaurantData(),
  ),
);

deny(
  'Restaurant: Customer cannot create restaurant',
  () => setDoc(
    restaurantRef(customerDb, 'customer_restaurant'),
    restaurantData(),
  ),
);

deny(
  'Restaurant: Unverified administrator cannot create restaurant',
  () => setDoc(
    restaurantRef(unverifiedAdminDb, 'unverified_restaurant'),
    restaurantData(),
  ),
);

const invalidRestaurants = [
  {
    name: 'invalid restaurant name',
    data: () => restaurantData({ name: '' }),
  },
  {
    name: 'missing required field',
    data: () => {
      const data = restaurantData();
      delete data.address;
      return data;
    },
  },
  {
    name: 'unauthorized additional field',
    data: () => restaurantData({ ownerId: 'admin_001' }),
  },
  {
    name: 'non-zero initial rating',
    data: () => restaurantData({ rating: 5 }),
  },
  {
    name: 'non-zero initial review count',
    data: () => restaurantData({ reviewCount: 10 }),
  },
  {
    name: 'invalid latitude',
    data: () => restaurantData({ latitude: 100 }),
  },
  {
    name: 'invalid active status',
    data: () => restaurantData({ isActive: 'true' }),
  },
];

invalidRestaurants.forEach((item, index) => {
  deny(
    `Restaurant: Reject creation with ${item.name}`,
    () => setDoc(
      restaurantRef(adminDb, `invalid_restaurant_${index}`),
      item.data(),
    ),
  );
});

// ==============================================
// RESTAURANT UPDATE AND DELETE SECURITY
// ==============================================

allow(
  'Restaurant: Administrator can update restaurant details',
  () => updateDoc(
    restaurantRef(adminDb),
    {
      name: 'Updated Security Test Restaurant',
      address: 'Jaffna, Sri Lanka',
    },
  ),
);

deny(
  'Restaurant: Customer cannot update restaurant details',
  () => updateDoc(
    restaurantRef(customerDb),
    { name: 'Unauthorized Restaurant Update' },
  ),
);

deny(
  'Restaurant: Unverified administrator cannot update details',
  () => updateDoc(
    restaurantRef(unverifiedAdminDb),
    { name: 'Unauthorized Administrator Update' },
  ),
);

test(
  'Restaurant: Administrator can deactivate and reactivate restaurant',
  async () => {
    const reference = restaurantRef(adminDb);

    await assertSucceeds(
      updateDoc(reference, { isActive: false }),
    );

    try {
      const snapshot = await getDocFromServer(reference);

      assert.equal(
        snapshot.data().isActive,
        false,
      );
    } finally {
      await assertSucceeds(
        updateDoc(reference, { isActive: true }),
      );
    }

    const restored = await getDocFromServer(reference);

    assert.equal(restored.data().isActive, true);
  },
);

deny(
  'Restaurant: Reject invalid restaurant status update',
  () => updateDoc(
    restaurantRef(adminDb),
    { isActive: 'false' },
  ),
);

deny(
  'Restaurant: Administrator cannot manipulate rating',
  () => updateDoc(
    restaurantRef(adminDb),
    { rating: 5 },
  ),
);

deny(
  'Restaurant: Administrator cannot manipulate review count',
  () => updateDoc(
    restaurantRef(adminDb),
    { reviewCount: 100 },
  ),
);

deny(
  'Restaurant: Reject combined details and status update',
  () => updateDoc(
    restaurantRef(adminDb),
    {
      name: 'Combined Restaurant Update',
      isActive: false,
    },
  ),
);

deny(
  'Restaurant: Administrator cannot permanently delete restaurant',
  () => deleteDoc(restaurantRef(adminDb)),
);

deny(
  'Restaurant: Customer cannot delete restaurant',
  () => deleteDoc(restaurantRef(customerDb)),
);

// ==============================================
// OPENING HOURS SECURITY
// ==============================================

allow(
  'Opening Hours: Administrator can update normal opening hours',
  () => updateDoc(
    restaurantRef(adminDb),
    {
      openingTime: '09:00',
      closingTime: '21:00',
    },
  ),
);

allow(
  'Opening Hours: Administrator can save overnight opening hours',
  () => updateDoc(
    restaurantRef(adminDb),
    {
      openingTime: '18:00',
      closingTime: '02:00',
    },
  ),
);

allow(
  'Opening Hours: Administrator can clear opening hours',
  () => updateDoc(
    restaurantRef(adminDb),
    {
      openingTime: '',
      closingTime: '',
    },
  ),
);

const invalidHours = [
  {
    name: 'hour outside valid range',
    openingTime: '24:00',
    closingTime: '22:00',
  },
  {
    name: 'invalid minutes',
    openingTime: '08:75',
    closingTime: '22:00',
  },
  {
    name: 'identical opening and closing times',
    openingTime: '10:00',
    closingTime: '10:00',
  },
  {
    name: 'missing closing time',
    openingTime: '08:00',
    closingTime: '',
  },
  {
    name: 'invalid time format',
    openingTime: '8 AM',
    closingTime: '10 PM',
  },
  {
    name: 'invalid data type',
    openingTime: 800,
    closingTime: '22:00',
  },
];

invalidHours.forEach((item) => {
  deny(
    `Opening Hours: Reject ${item.name}`,
    () => updateDoc(
      restaurantRef(adminDb),
      {
        openingTime: item.openingTime,
        closingTime: item.closingTime,
      },
    ),
  );
});

deny(
  'Opening Hours: Customer cannot update opening hours',
  () => updateDoc(
    restaurantRef(customerDb),
    {
      openingTime: '08:00',
      closingTime: '22:00',
    },
  ),
);

deny(
  'Opening Hours: Unverified administrator cannot update hours',
  () => updateDoc(
    restaurantRef(unverifiedAdminDb),
    {
      openingTime: '08:00',
      closingTime: '22:00',
    },
  ),
);

deny(
  'Opening Hours: Reject combined opening hours and details update',
  () => updateDoc(
    restaurantRef(adminDb),
    {
      openingTime: '08:00',
      closingTime: '22:00',
      name: 'Unauthorized Combined Update',
    },
  ),
);

// ==============================================
// FOOD MENU READ SECURITY
// ==============================================

allow(
  'Food Menu: Customer can read active restaurant menu item',
  () => getDocFromServer(menuRef(customerDb)),
);

test(
  'Food Menu: Customer can query available food items',
  async () => {
    const snapshot = await assertSucceeds(
      getDocsFromServer(
        query(
          menuCollection(customerDb),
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
  'Food Menu: Customer cannot read inactive restaurant menu',
  () => getDocFromServer(
    menuRef(
      customerDb,
      'menu_001',
      inactiveRestaurantId,
    ),
  ),
);

deny(
  'Food Menu: Customer cannot list inactive restaurant menu',
  () => getDocsFromServer(
    menuCollection(customerDb, inactiveRestaurantId),
  ),
);

allow(
  'Food Menu: Administrator can read inactive restaurant menu',
  () => getDocsFromServer(
    menuCollection(adminDb, inactiveRestaurantId),
  ),
);

allow(
  'Food Menu: Current rules permit reading unavailable items in active restaurants',
  () => getDocFromServer(
    menuRef(customerDb, 'menu_unavailable'),
  ),
);

deny(
  'Food Menu: Unverified customer cannot read menu',
  () => getDocFromServer(menuRef(unverifiedDb)),
);

allow(
  'Food Menu: Verified customer can list active restaurant menu',
  () => getDocsFromServer(
    menuCollection(customerDb),
  ),
);

// ==============================================
// FOOD MENU CREATION SECURITY
// ==============================================

allow(
  'Food Menu: Administrator can create valid food item',
  () => setDoc(
    menuRef(adminDb, 'menu_new'),
    menuData({
      name: 'Chicken Kottu',
      price: 950,
    }),
  ),
);

deny(
  'Food Menu: Customer cannot create food item',
  () => setDoc(
    menuRef(customerDb, 'customer_menu'),
    menuData(),
  ),
);

deny(
  'Food Menu: Unverified administrator cannot create food item',
  () => setDoc(
    menuRef(unverifiedAdminDb, 'unverified_menu'),
    menuData(),
  ),
);

deny(
  'Food Menu: Administrator cannot create menu in missing restaurant',
  () => setDoc(
    menuRef(
      adminDb,
      'menu_new',
      'missing_restaurant',
    ),
    menuData(),
  ),
);

const invalidMenuItems = [
  {
    name: 'zero price',
    data: { price: 0 },
  },
  {
    name: 'negative price',
    data: { price: -100 },
  },
  {
    name: 'price exceeding maximum',
    data: { price: 1000001 },
  },
  {
    name: 'more than two decimal places',
    data: { price: 250.555 },
  },
  {
    name: 'invalid food name',
    data: { name: '' },
  },
  {
    name: 'unauthorized additional field',
    data: { restaurantId },
  },
  {
    name: 'invalid image URL',
    data: { imageUrl: 'ftp://example.com/image.jpg' },
  },
];

invalidMenuItems.forEach((item, index) => {
  deny(
    `Food Menu: Reject creation with ${item.name}`,
    () => setDoc(
      menuRef(adminDb, `invalid_menu_${index}`),
      menuData(item.data),
    ),
  );
});

// ==============================================
// FOOD MENU UPDATE AND DELETE SECURITY
// ==============================================

allow(
  'Food Menu: Administrator can update food price',
  () => updateDoc(
    menuRef(adminDb),
    { price: 950.50 },
  ),
);

test(
  'Food Menu: Administrator can disable and enable food item',
  async () => {
    const reference = menuRef(adminDb);

    await assertSucceeds(
      updateDoc(reference, { isAvailable: false }),
    );

    try {
      const snapshot = await getDocFromServer(reference);

      assert.equal(
        snapshot.data().isAvailable,
        false,
      );
    } finally {
      await assertSucceeds(
        updateDoc(reference, { isAvailable: true }),
      );
    }

    const restored = await getDocFromServer(reference);

    assert.equal(
      restored.data().isAvailable,
      true,
    );
  },
);

deny(
  'Food Menu: Customer cannot change food price',
  () => updateDoc(
    menuRef(customerDb),
    { price: 1 },
  ),
);

deny(
  'Food Menu: Customer cannot change availability',
  () => updateDoc(
    menuRef(customerDb),
    { isAvailable: false },
  ),
);

deny(
  'Food Menu: Administrator cannot save invalid price',
  () => updateDoc(
    menuRef(adminDb),
    { price: -50 },
  ),
);

deny(
  'Food Menu: Administrator cannot save invalid availability',
  () => updateDoc(
    menuRef(adminDb),
    { isAvailable: 'false' },
  ),
);

deny(
  'Food Menu: Administrator cannot add unauthorized fields',
  () => updateDoc(
    menuRef(adminDb),
    { ownerId: 'admin_001' },
  ),
);

deny(
  'Food Menu: Administrator cannot permanently delete food item',
  () => deleteDoc(menuRef(adminDb)),
);

deny(
  'Food Menu: Customer cannot delete food item',
  () => deleteDoc(menuRef(customerDb)),
);