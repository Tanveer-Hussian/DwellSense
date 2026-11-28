// Scripts for firebase messaging service worker
importScripts("https://www.gstatic.com/firebasejs/10.7.0/firebase-app-compat.js");
importScripts("https://www.gstatic.com/firebasejs/10.7.0/firebase-messaging-compat.js");

firebase.initializeApp({
  apiKey: "AIzaSyDkyPpECie2QGI3SPeCx4kQPzn15v6_YIc",
  authDomain: "smart-hostel-system-9f924.firebaseapp.com",
  projectId: "smart-hostel-system-9f924",
  storageBucket: "smart-hostel-system-9f924.firebasestorage.app",
  messagingSenderId: "1024160107828",
  appId: "1:1024160107828:android:5bb9cbc57381d7f552a961",
});

const messaging = firebase.messaging();

messaging.onBackgroundMessage((payload) => {
  console.log('[firebase-messaging-sw.js] Received background message ', payload);
  const notificationTitle = payload.notification?.title || 'Notification';
  const notificationOptions = {
    body: payload.notification?.body || '',
    icon: '/icons/Icon-192.png'
  };

  self.registration.showNotification(notificationTitle, notificationOptions);
});
