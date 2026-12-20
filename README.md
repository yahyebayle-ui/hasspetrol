# HASS Petrol

Nidaam Af-Soomaali ah oo lagu maamulo kaydka shidaalka, iibka, lacagaha,
kharashaadka, faa’iidada, warbixinnada iyo shaqaalaha.

## Bilaabid

```sh
flutter pub get
flutter run
```

App-ku wuxuu ku xiran yahay Firebase project `testexam-44060`. Xogta xarun
kasta waxaa lagu kaydiyaa Cloud Firestore, iyadoo la kala soocayo UID-ga
akoontiga Firebase Authentication. Ku gal isla iimaylka iyo furaha sirta ah
qalab kasta si aad u hesho xogtaada. Xogta hore ee browser-ka waxaa loo wareejiyaa
Firestore marka ugu horraysa ee la galo haddii xog daruurta ku jirta aysan
jirin.

Firestore location: `eur3` (Europe multi-region). Goobtan lama beddeli karo.
Xeerarka kaydka waxay oggol yihiin akhris/qoris oo keliya marka UID-ga
isticmaaluhu la mid yahay aqoonsiga dukumentiga; faylka xeerarku waa
[`firestore.rules`](firestore.rules). Firebase web config wuxuu yaal
[`lib/firebase_options.dart`](lib/firebase_options.dart).

Firebase Console-ka waxaa laga hawlgeliyay Email/Password sign-in, waxaana
loo diiwaangeliyay web app-ka HASS Petrol. Samee akoonka ugu horreeya adigoo
dooranaya “Akoon ma lihid? Samee mid cusub”. Xogta qalabka weli waa la kaydiyaa
haddii isku-xirka daruurtu go’o; fariin ayaa muujinaysa marka waafajinta
Firebase ay fashilanto. Dhammaan qiimayaasha lacagtu waa USD.

App-ka web-ka ah waxaa lagu dhisi karaa `flutter build web`.
