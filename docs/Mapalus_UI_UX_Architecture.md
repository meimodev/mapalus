# Mapalus App - Comprehensive UI/UX & System Architecture Blueprint

**Purpose:** This document serves as a strict structural and behavioral guideline for AI coding assistants or human developers. It translates the "Mapalus" executive strategy (Simple, Elegant, Manado-focused local services and inter-city transport) into concrete UI components, user flows, and state management rules.

---

## 1. Global Design System (Design Tokens)

To maintain the "Simple and Elegant" theme, the UI must strictly adhere to the following constraints:

### A. Color Palette
*   **Primary Background:** `#FAFAFA` (Off-white, reduces eye strain, promotes elegance).
*   **Surface/Card Color:** `#FFFFFF` (Pure white, subtle shadow `0px 4px 12px rgba(0,0,0,0.05)` for elevation).
*   **Primary Accent:** `#1E3A8A` (Deep Ocean Blue - represents Manado's coastal identity. Used *only* for primary Call-to-Action buttons and active states).
*   **Secondary Accent:** `#10B981` (Emerald Green - used for success states, active driver status, fresh groceries).
*   **Text Primary:** `#111827` (Near black for maximum readability).
*   **Text Secondary:** `#6B7280` (Muted gray for subtitles, placeholders).

### B. Typography
*   **Font Family:** `Inter` or `SF Pro Display` (Clean, geometric sans-serif).
*   **Hierarchy:**
    *   H1 (Headers): 24pt, Bold.
    *   H2 (Section Titles): 18pt, Semi-Bold.
    *   Body 1 (Standard text): 14pt, Regular.
    *   Caption: 12pt, Medium (Used for timestamps, statuses).

### C. Spacing & Layout
*   Strict 8pt grid system. Components should have padding/margins in multiples of 8 (8, 16, 24, 32).
*   **Corner Radius:** `12px` or `16px` for cards and buttons (soft, approachable, elegant).

---

## 2. App Structure & Navigation Model

**Framework Assumption:** React Native / Flutter (Component-based architecture).
**Navigation Pattern:** Bottom Tab Navigation with Stack Navigators inside each tab.

### Bottom Tab Bar (Main App)
1.  **Home** (Dashboard & Discovery)
2.  **Search** (Universal search for all services)
3.  **Orders** (Active tracking & History)
4.  **Profile** (Settings, Saved Locations, Payment Methods)

---

## 3. Main App UI/UX Flows (User Facing)

### A. Home Screen (Dashboard)
*   **State Requirement:** Must load instantly. Data fetching should be skeleton-loaded.
*   **Components:**
    *   `[Header]`: Greeting `Text` + User's current brief location (e.g., "Megamas, Manado") + Notification `Icon`.
    *   `[Hero Banner]`: Optional, single elegant carousel card. No flashing ads. High-quality image only.
    *   `[Service Grid]`: 2x2 or 4x1 grid of `Touchable` cards.
        *   Food (Icon: Cutlery)
        *   Groceries (Icon: Basket)
        *   Laundry (Icon: Hanger)
        *   Inter-City (Icon: Car/Map)
    *   `[Recent Activity]`: Horizontal `ScrollView` of previous orders for 1-tap reordering.

### B. Service Flow: Inter-City Taxi (Advance Booking)
*   **Purpose:** Frictionless scheduling of long-distance trips.
*   **Components & UX Step-by-Step:**
    1.  `[Route Input]`: Two `TextField` components (Pickup & Drop-off). Utilizes Google Places API restricted to North Sulawesi/Minahasa regions.
    2.  `[Date & Time Picker]`: Custom bottom-sheet `Modal`. Clean iOS-style wheel picker or simple calendar grid. 
    3.  `[Vehicle Selection]`: Vertical list of `VehicleCard` components (Standard, Premium). Shows fixed price.
    4.  `[Checkout CTA]`: Fixed bottom `Button` ("Book Ride for [Date]").

### C. Service Flow: Food & Groceries
*   **Purpose:** Elegant browsing without visual clutter.
*   **Components:**
    *   `[Merchant List]`: Large images, minimalist text.
    *   `[Menu/Product Grid]`: 2-column layout. Each `ProductCard` has a highly visible "+" button.
    *   `[Floating Cart Bar]`: Appears at the bottom only when items are added. Displays total item count and price, with "Checkout" button.

### D. Checkout & Pinpoint Geolocation
*   **Purpose:** High accuracy for Manado's specific addresses.
*   **Components:**
    *   `[Map View]`: Full-bleed map component on top half of screen. User drags the *map* (pin stays centered) for precision.
    *   `[Address Form]`: Bottom sheet overlay. Auto-filled street name, manual entry for "Patokan" (local landmark cue, highly necessary in Indonesia).
    *   `[Payment Selector]`: Radio buttons for Cash, E-Wallet, QRIS.

### E. Active Order Tracking
*   **Purpose:** Reduce user anxiety through transparency.
*   **Components:**
    *   `[Status Timeline]`: Vertical stepper component (Confirming -> Preparing -> Assigned -> Delivering).
    *   `[Driver/Merchant Card]`: Shows profile picture, name, rating, and quick-action icons (Call, Chat).
    *   `[Live Map]`: Polling GPS coordinates from Partner App.

---

## 4. Mapalus Partner App (Merchant/Driver Facing)

**Purpose:** Pure utility. High contrast, immediate readability in distracting environments (kitchens, driving).
**Navigation Pattern:** Top-Tab or Drawer (to maximize screen space for active tasks).

### A. Merchant Dashboard (Food/Groceries/Laundry)
*   **UI Focus:** Incoming order visibility.
*   **Components:**
    *   `[Incoming Order Alert]`: Full-screen modal or bright, high-contrast card that interrupts the flow. Requires explicit "Accept" or "Decline" interaction.
    *   `[Order List]`: Segmented control (New, Processing, Ready for Pickup).
    *   `[Inventory Toggle]`: Simple list with `Switch` components to instantly mark items as "Sold Out" (Updates Main App database in real-time).

### B. Driver Dashboard (Inter-City & Delivery)
*   **UI Focus:** Safety, scheduling, and navigation.
*   **Components:**
    *   `[Itinerary View]`: Chronological list of advance bookings for Inter-City trips.
    *   `[Active Job Screen]`: Massive typography for pickup/drop-off addresses. 
    *   `[Action Slider]`: Instead of a button, use a "Swipe to Confirm Pickup" component to prevent accidental taps while moving.

---

## 5. State Management & Edge Cases

To ensure a robust application, the UI must gracefully handle the following states:

1.  **Loading States:** Use `SkeletonLoaders` matching the shape of the content instead of generic spinner rings. Maintains the illusion of speed and elegance.
2.  **Empty States:** If a user has no orders, show a beautifully illustrated vector (e.g., a stylized clean laundry basket) with a friendly prompt ("Looks like you're all caught up!").
3.  **Error Handling (Network):** Non-intrusive toast notifications at the top of the screen ("Connection lost. Reconnecting...") rather than blocking alert modals.
4.  **No Drivers Available:** For immediate requests, gracefully inform the user and offer a scheduled alternative rather than leaving them in an endless loading loop.
