# Play Store listing – draft copy

App id: `com.avijit.ludosnakes`

## What is in this folder

| File | Play Console field | Spec |
|---|---|---|
| `app_icon_512.png` | App icon | 512 × 512, 32-bit PNG (< 1 MB) |
| `feature_graphic_1024x500.png` | Feature graphic | 1024 × 500 |
| `screenshots/phone_01.png` … `phone_08.png` | Phone screenshots | 1080 × 1920 (9:16), 8 images (min 2, max 8) |
| `video/ludo_snakes_promo_1080p.mp4` | Promo video | Upload to YouTube, paste the URL in Play Console |

The screenshots and video use the real app UI (rendered from the Flutter code, with
computer-controlled players for the gameplay clips).
The promo video is silent – add royalty-free music in YouTube Studio if you want sound.

## Title (max 30)

Ludo & Snakes

## Short description (max 80)

Ludo and Snakes & Ladders: play the computer, friends or online. Climb the ranks!

## Full description (max 4000)

Roll the dice and race to the top with Ludo & Snakes – two classic board games in one app.

LUDO
• 5 ways to play: Classic, 1 Kill Win, Quick, Popular and Risky
• 2 to 4 players, with safe stars and token captures
• Pick your opponents: play the computer, pass the phone around the table, invite friends or jump into an online room

SNAKES & LADDERS
• Climb the ladders, slide down the snakes and race to square 100
• A fresh, colourful board with smooth dice and token animations

COMPETE AND RANK UP
• Earn rank points with every win and climb from Bronze to Silver, Gold, Platinum, Diamond, Master and Legend
• Seasonal leaderboard and tournaments
• Choose your computer opponent's difficulty

REWARDS EVERY DAY
• Daily login streak with bigger prizes each day
• Free daily spin
• Three new missions every day and achievements to unlock
• Level up with XP and collect coins and gems

MAKE IT YOURS
• 5 board themes: Classic, Desert, Ocean, Forest and Midnight
• Pick your avatar and name
• Sound effects and vibration you can switch on or off
• Sign in with Google or Facebook to keep your progress safe

LUDO PRO – ONE-TIME PURCHASE
Unlock every board theme, now and in the future, and get a crown badge on your profile.
Pay once, own forever. No subscription.

Download Ludo & Snakes and roll the dice!

## Before you publish

1. The screenshots show a sample player ("Aarav") and sample computer opponents – nothing
   that belongs to a real person or another game.
2. Play Console → Monetize → In-app products: create `ludo_pro_unlock` (managed product).
3. Content rating questionnaire: board game, no violence, no real-money gambling.
4. Data safety form: the app uses Firebase (anonymous/Google/Facebook sign-in, Firestore
   for cloud save and leaderboard) and AdMob – declare accordingly.
5. Replace the AdMob test ids and the Facebook placeholders (`android/app/src/main/res/values/facebook.xml`)
   before release.
