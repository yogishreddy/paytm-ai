# Paytm Shield AI

**Build for India AI Hackathon · Team Paisa Vasul**
Yogish Reddy Dwarampudi, Bobby Nandigam and Yaswanth Gudluru

An interactive Flutter simulator of a payment intervention before PIN entry. Compare two endings to a ₹48,000 digital arrest scam, test an unfamiliar message and prepare a local incident summary. [Original proposal](docs/Paytm_Shield_AI_One_Page.pdf)

| Choose a scenario | Pause before approval | Review the evidence |
|---|---|---|
| ![Home](docs/screens/home.png) | ![Warning](docs/screens/warning.png) | ![Model lab](docs/screens/metrics.png) |

[Watch the 36-second silent walkthrough](docs/Shield-Walkthrough.mp4) · [Android build and tests](https://github.com/yogishreddy/paytm-ai/actions/runs/50363759981)

## Three-minute walkthrough

1. Tap **Try the digital arrest demo**. Enable **Use demo device signals** to include the simulated call and screen sharing. The preset message is analyzed even with those flags off.
2. Tap **Simulate without Shield** → **Simulate approval**. On the receipt, tap **Replay with Shield** to run the same payment through the models.
3. Choose Hindi or Telugu, tap Listen, then cancel. Prepare an attempted scam report. Review the message before opting to include it in the PDF. For a different ending, stop simulated sharing, review the updated assessment and confirm verification before continuing.
4. From Home try **Routine purchase** and **Failed debit**. The latter generates a debit dispute after checkout. Use **Custom payment** for unseen combinations.
5. Open **Scam scanner**. Try “Your parcel is blocked. Pay customs now” or paste `upi://pay?pa=shop%40demo&pn=Tea%20Shop&am=120&cu=INR`. Android also accepts a single QR image or Latin-text screenshot through the system picker. The app never opens the destination. Only whole-rupee amounts are imported. Check the editable simulated recipient and amount.
6. Open **Model lab** for the synthetic confusion matrix and a local timing measurement. Allow for device-dependent latency.

## Run and check

Flutter 3.47.1, Dart 3.13.1. For Android use JDK 17 and the Android SDK. For iOS use Xcode on macOS. Android image recognition uses bundled ML Kit models. Text entry works on all targets.

```sh
flutter pub get
flutter analyze
flutter test
flutter run
flutter build apk --debug
flutter build web --no-web-resources-cdn
```

The GitHub Actions **Shield demo** workflow produces a debug APK under **Artifacts → shield-android** on success. For web, serve build/web from an HTTP server. Test Hindi and Telugu voices on the presenting device and install offline voices as needed. Run `flutter test test/render.dart` to refresh the 390 × 844 screenshots.

## How the score works

- [Training script](ml/train.py) generates 30,000 synthetic training and 6,000 held-out payments with a fixed random seed and a 22% simulated fraud prior. The same generator produces both splits. Binary observations overlap between classes. Unavailable device signals use a separate value of −1.
- [Local inference](lib/risk.dart) traverses a 32-tree random forest using log amount, amount relative to usual, new payee, unknown call, sharing, flagged link, rapid payments and new device. The app also evaluates TF-IDF unigrams and bigrams with a separate English logistic regression classifier. It abstains below 0.40 or with no matching terms.
- The displayed score takes the maximum of the rounded forest score and safety floors. Sharing sets a minimum of 95 and holds the payment. Suspicious text sets 75. A flagged link or unknown call during a new transfer of ₹2,000 or more sets 70. A first payment of ₹2,000 or more at eight times the usual amount sets 45. An unverified link sets 40. Scores from 40 require confirmation. These thresholds are demo choices. The score is neither calibrated nor a guarantee of safety.
- Forest-only results at 0.50 on the synthetic holdout were 89.48% precision, 80.78% recall, 84.91% F1 and 2.64% false positives. The English classifier matched 16 of 16 hand-written holdout examples before abstention after training on 48 examples. Both tasks are illustrative. Neither evaluates real incidents, total policy friction, fraud-loss reduction or the proposed 45-day pilot.
- Rebuild the checked-in [model artifact](assets/model.json) in a clean Python 3.14 environment with `python -m pip install -r ml/requirements.txt` then `python ml/train.py`. Flutter tests check exported predictions against Python examples.

## Boundaries

This independently built demo collects no PIN, moves no money and files no complaints. Names, addresses, device flags, history and outcomes are simulated. No background clipboard, call or screen monitoring. QR decoding cannot verify identity. English, Hindi and Telugu are available for warning advice and key actions. Other controls are primarily English. Speech uses the configured system engine, which may require connectivity. No model server or API key is required. Images are processed on Android. User-initiated copies and exports can leave the app. Use fictional examples only.

For the reporting reference see the [Government of India description of 1930 and the cybercrime portal](https://www.pib.gov.in/PressReleasePage.aspx?PRID=2287674&lang=1&reg=1). Bank, Paytm, NPCI, DoT and I4C integrations require separate access and validation. No official affiliation is implied.

Bundled Noto Sans Devanagari and Telugu fonts are distributed under their respective [Devanagari](assets/Devanagari-OFL.txt) and [Telugu](assets/Telugu-OFL.txt) licenses.

## Inspect a decision

Expand **How AI made this decision** below Cancel payment. The card separates the forest score, top text-class confidence and applicable minimum scores. The preview recomputes the model and rules with the call or sharing switched off, leaving the actual hold intact. A message can be inconclusive even when transaction risk is low. The scanner is English-only. Observed signals are context, not per-feature attribution.

## Checkout policy benchmark

Run `python ml/evaluate.py` with the pinned dependencies. This Python replay uses the shipped trees and text parameters and mirrors Dart rules. It checks the forest confusion matrix before counting confirmations and holds at 40/100 on the same 6,000 synthetic payments. Training and evaluation use the same generator. Training also ran with Python 3.12 and the pinned packages, reproducing the forest metrics and 16/16 pre-abstention labels.

| Evaluation | Routine flagged / 4,694 | Fraud flagged / 1,306 |
| --- | ---: | ---: |
| Forest alone at 0.50 | 124 (2.64%) | 1,055 (80.78%) |
| Checkout policy without messages | 315 (6.71%) | 1,125 (86.14%) |
| Checkout policy with artificial message mix | 759 (16.17%) | 1,144 (87.60%) |

Both policy runs include 304 sharing holds. The generator has no paired messages. The stress test assigns 85% empty text and 5% each grocery text, courier scam text and a demo UPI link independently of labels. It measures sensitivity to extra warnings. These rates cannot establish real-world fraud prevention, payment abandonment or pilot success.
