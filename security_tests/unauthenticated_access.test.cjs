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
let guestDb;
let customerDb;

const customerId = 'customer_001';
const restaurantId = 'restaurant_001';

const createdAt = Timestamp.fromMillis(1700000000000);

// Sample user profile.
const userData = {
  fullName: 'Test Customer',
  email: 'customer@example.com',
  createdAt,
};

// Sample restaurant.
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

// Sample menu item.
const menuItemData = {
  name: 'Chicken Fried Rice',
  description: 'Freshly prepared chicken fried rice.',
  category: 'Main Course',
  price: 850,
  imageUrl: '',
  isAvailable: true,
};

// Sample delivery method.
const deliveryMethodData = {
  name: 'Home Delivery',
  description: 'Delivery directly to your doorstep.',
  deliveryFee: 350.50,
  estimatedTime: '25-35 minutes',
  contactNumber: '',
  orderUrl: '',
  isAvailable: true,
};

// Sample restaurant review.
const reviewData = {
  restaurantId,
  userId: customerId,
  authorName: 'Test Customer',
  rating: 5,
  comment: 'Excellent food and service.',
  createdAt,
  updatedAt: createdAt,
};

// Sample favourite restaurant.
const favoriteData = {
  restaurantId,
  createdAt,
};

const protectedCollections = [
  {
    name: 'User Profiles',
    collectionPath: 'users',
    existingId: customerId,
    newId: 'customer_003',
    data: userData,
    createData: () => ({
      fullName: 'New Customer',
      email: 'newcustomer@example.com',
      createdAt: serverTimestamp(),
    }),
    updateData: () => ({
      fullName: 'Updated Customer',
    }),
  },
  {
    name: 'Restaurants',
    collectionPath: 'restaurants',
    existingId: restaurantId,
    newId: 'restaurant_003',
    data: restaurantData,
    createData: () => ({
      ...restaurantData,
      name: 'New Restaurant',
    }),
    updateData: () => ({
      name: 'Updated Restaurant',
    }),
  },
  {
    name: 'Food Menu Items',
    collectionPath:
      `restaurants/${restaurantId}/menuItems`,
    existingId: 'menu_001',
    newId: 'menu_002',
    data: menuItemData,
    createData: () => ({
      ...menuItemData,
      name: 'Chicken Kottu',
    }),
    updateData: () => ({
      price: 950,
    }),
  },
  {
    name: 'Delivery Methods',
    collectionPath:
      `restaurants/${restaurantId}/deliveryMethods`,
    existingId: 'delivery_001',
    newId: 'delivery_002',
    data: deliveryMethodData,
    createData: () => ({
      ...deliveryMethodData,
      name: 'Express Delivery',
    }),
    updateData: () => ({
      deliveryFee: 500,
    }),
    availableOnly: true,
  },
  {
    name: 'Restaurant Reviews',
    collectionPath:
      `restaurants/${restaurantId}/reviews`,
    existingId: customerId,
    newId: 'customer_002',
    data: reviewData,
    createData: () => ({
      ...reviewData,
      userId: 'customer_002',
      authorName: 'Second Customer',
      createdAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
    }),
    updateData: () => ({
      rating: 4,
      comment: 'Updated restaurant review.',
      updatedAt: serverTimestamp(),
    }),
  },
  {
    name: 'Customer Favorites',
    collectionPath: `users/${customerId}/favorites`,
    existingId: restaurantId,
    newId: 'restaurant_002',
    data: favoriteData,
    createData: () => ({
      restaurantId: 'restaurant_002',
      createdAt: serverTimestamp(),
    }),
    updateData: () => ({
      createdAt: serverTimestamp(),
    }),
  },
];

// Initialize the local Firestore security test environment.
before(async () => {
  const rules = fs.readFileSync(
    path.join(__dirname, 'firestore.rules'),
    'utf8',
  );

  assert.ok(
    rules.includes('match /deliveryMethods/'),
    'The Firestore rules must include Delivery Methods rules.',
  );

  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: {
      host: '127.0.0.1',
      port: 8080,
      rules,
    },
  });

  // Clear only the isolated emulator database.
  await testEnv.clearFirestore();

  // Seed controlled test data without applying security rules.
  await testEnv.withSecurityRulesDisabled(
    async (context) => {
      const db = context.firestore();

      for (const item of protectedCollections) {
        await setDoc(
          doc(db, item.collectionPath, item.existingId),
          item.data,
        );
      }

      await setDoc(
        doc(db, 'restaurants', 'restaurant_002'),
        {
          ...restaurantData,
          name: 'Second Test Restaurant',
        },
      );

      await setDoc(
        doc(db, 'users', 'customer_002'),
        {
          fullName: 'Second Customer',
          email: 'second@example.com',
          createdAt,
        },
      );
    },
  );

  // Create an unauthenticated database connection.
  guestDb = testEnv
    .unauthenticatedContext()
    .firestore();

  // Create a verified customer connection for control tests.
  customerDb = testEnv
    .authenticatedContext(customerId, {
      email: 'customer@example.com',
      email_verified: true,
    })
    .firestore();
});

// Close test connections after testing.
after(async () => {
  if (testEnv) {
    await testEnv.cleanup();
  }
});

// Verify that authenticated users can read permitted data.
// These tests prevent a deny-all configuration from appearing valid.
for (const item of protectedCollections) {
  test(
    `Control: Verified customer can read ${item.name}`,
    async () => {
      const result = await assertSucceeds(
        getDoc(
          doc(
            customerDb,
            item.collectionPath,
            item.existingId,
          ),
        ),
      );

      assert.equal(result.exists(), true);
    },
  );
}

// Test unauthenticated access to protected collections.
for (const item of protectedCollections) {
  test(
    `${item.name}: Reject unauthenticated document read`,
    async () => {
      await assertFails(
        getDoc(
          doc(
            guestDb,
            item.collectionPath,
            item.existingId,
          ),
        ),
      );
    },
  );

  test(
    `${item.name}: Reject unauthenticated collection listing`,
    async () => {
      const collectionRef = collection(
        guestDb,
        item.collectionPath,
      );

      const request = item.availableOnly
        ? query(
            collectionRef,
            where('isAvailable', '==', true),
          )
        : collectionRef;

      await assertFails(getDocs(request));
    },
  );

  test(
    `${item.name}: Reject unauthenticated document creation`,
    async () => {
      await assertFails(
        setDoc(
          doc(
            guestDb,
            item.collectionPath,
            item.newId,
          ),
          item.createData(),
        ),
      );
    },
  );

  test(
    `${item.name}: Reject unauthenticated document update`,
    async () => {
      await assertFails(
        updateDoc(
          doc(
            guestDb,
            item.collectionPath,
            item.existingId,
          ),
          item.updateData(),
        ),
      );
    },
  );

  test(
    `${item.name}: Reject unauthenticated document deletion`,
    async () => {
      await assertFails(
        deleteDoc(
          doc(
            guestDb,
            item.collectionPath,
            item.existingId,
          ),
        ),
      );
    },
  );
}