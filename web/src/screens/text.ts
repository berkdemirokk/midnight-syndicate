/** Every word of the garage and career screens, Turkish and English, and how numbers are written. */
import { TR } from '../ctx';

export const num = (v: number, d = 0): string => v.toLocaleString(TR ? 'tr-TR' : 'en-GB', { minimumFractionDigits: d, maximumFractionDigits: d });
export const lira = (v: number): string => `₺${num(v)}`;
export const clock = (t: number): string => { const cs = Math.round(t * 100); return `${Math.floor(cs / 6000)}:${((cs % 6000) / 100).toFixed(2).padStart(5, '0').replace('.', TR ? ',' : '.')}`; };
export const ordinal = (n: number): string => (TR ? `${n}.` : `${n}${['th', 'st', 'nd', 'rd'][n] ?? 'th'}`);

const tr = {
  place: 'İstanbul Garaj', race: 'Yarışa çık', tune: 'Modifiye et', back: 'Garaj', fleet: 'Koleksiyon', n: (k: number) => `${k} araç`, soon: 'Yakında', paint: 'Renk', grade: 'Sınıf',
  top: 'Maks. hız', sprint: 'Hızlanma 0–100', grip: 'Yol tutuşu', brake: 'Fren mesafesi', s: 'sn', power: 'Güç',
  money: 'Para', daily: 'Günün Yarışı', streak: (k: number) => `Seri: ${k} gün`, taken: 'Bugünün ödülü alındı', lent: (car: string) => `Araç: ${car}`,
  mode: { circuit: 'Tur yarışı', knockout: 'Eleme', duel: 'Düello', time: 'Zamana karşı', drift: 'Drift', chase: 'Kovalamaca' }, rule: { circuit: 'Çizgiyi ilk sen geç.', knockout: 'Her turda sonuncu elenir.', duel: (w: string) => `${w} ile teke tek. Kazanman gerek.`, time: (t: string) => `Tek başınasın, ${t} altında bitir.`, drift: (p: string) => `Kayarak ${p} puan topla, duvara değme.`, chase: 'Polisten kaç: sıkışma, durma.' },
  lost: 'Kaybettin', missed: 'Hedef kaçtı', busted: 'Yakalandın', escaped: 'Kaçtın', peak: (p: number) => `Yakalanma çubuğu en çok %${p} doldu`, out: 'Elendin', target: 'Hedefler', score: (p: string) => `Puanın: ${p}`, newScore: (p: string) => `Yeni en iyi puan: ${p}`, gapDuel: (w: string, s: string) => `${w} senden ${s} sn önce bitirdi`, wonDuel: (w: string) => `${w} geride kaldı`, fell: (lap: number, w: string) => `${lap}. tur: ${w} elendi`, you: 'sen',
  clear: 'İlk üçe gir, ödülü al', stars: 'Yıldız', settings: 'Ayarlar',
  buy: (p: string) => `Satın al · ${p}`, short: (p: string) => `${p} daha gerek`, ask: (name: string, p: string) => `${name}, ${p}. Satın alınsın mı?`, left: (p: string) => `Kalacak para: ${p}`, yes: 'Satın al', no: 'Vazgeç', joined: 'Garajına katıldı', tap: 'Devam etmek için dokun',
  upgrade: (p: string) => `Yükselt · ${p}`, maxed: 'En üst seviyede', level: (k: number) => `Seviye ${k}/5`, pick: 'Bir parça seç',
  races: 'Yarışlar', chapter: 'Bölüm', laps: (k: number) => `${k} tur`, seconds: (k: number) => `${k} sn`, rivals: 'Rakip güç', yours: 'Senin gücün', easy: 'Kolay', even: 'Dengeli', hard: 'Zor', brutal: 'Çok zor', purse: '1. ödülü', best: 'En iyin', go: 'Başla',
  after: (name: string) => `Önce “${name}” yarışını ilk üçte bitir`, needStars: (k: number) => `${k} yıldız daha gerek`,
  won: 'Kazandın', finished: (n: number) => `${ordinal(n)} bitirdin`, earned: 'Ödül', starsWon: (k: number) => (k ? `${k} yeni yıldız` : 'Yeni yıldız yok'), record: 'Yeni en iyi süren', time: 'Süren',
  clean: (k: number) => `3. yıldız: kazan ve duvara en fazla ${k} kez çarp`, newRace: (name: string) => `Yeni yarış açıldı: ${name}`, newCar: (name: string) => `Artık alabilirsin: ${name}`, next: 'Sonraki yarış', retry: 'Tekrar yarış',
  sound: 'Ses', music: 'Müzik', lang: 'Dil', on: 'Açık', off: 'Kapalı', credits: 'Yapımcılar', reset: 'Kaydı sıfırla', resetAsk: 'Bütün paran, araçların ve yıldızların silinecek. Bu geri alınamaz.', resetYes: 'Evet, sil', close: 'Kapat',
  haptics: 'Titreşim', picture: 'Görüntü', auto: 'Oto', sharp: 'Keskin', saving: 'Tasarruf', fps: 'Kare hızı', camera: 'Kamera', chase: 'Arkadan', far: 'Uzak', bonnet: 'Kaput', size: 'Düğme boyu', small: 'Küçük', normal: 'Normal', large: 'Büyük', sides: 'Düğme yönü', swapped: 'Ters',
  howTitle: 'Nasıl sürülür', howKeys: 'Yön ← →, gaz ↑, fren ↓, nitro boşluk tuşu. Start işaretinde nitroya basarsan fırlarsın.', howTouch: 'Araç kendi hızlanır. Yön düğmeleri bir yanda, fren ve nitro öbür yanda. Start işaretinde nitroya basarsan fırlarsın.', howDrift: 'Viraja dön, sonra frene kısa dokun: drift nitroyu doldurur.', start: 'Anladım, başla',
  loading: 'Yükleniyor', paused: 'Durakladı', padL: 'Sol', padR: 'Sağ', padB: 'Fren', resume: 'Devam et', restart: 'Baştan başla', quit: 'Garaja dön', night: 'gece', sunset: 'gün batımı', day: 'gündüz',
  menu: 'Menü', quitMenu: 'Menüye dön', career: 'Kariyer', go_on: (n: string) => `Devam et · ${n}`, dailyRace: 'Günün Yarışı', quick: 'Hızlı yarış', quickSub: 'Yer, saat, tür, tur', online: 'Online', onlineSub: '2–4 oyuncu', garage: 'Garaj', allRaces: 'Tüm yarışlar', levelShort: (k: number) => `Sv. ${k}`, noStreak: 'Seriyi başlat',
  place_: 'Yer', hour: 'Saat', modeL: 'Tür', lapsL: 'Tur', friendly: 'Dostluk yarışı: ödül ve yıldız yok',
  searching: 'Oyuncu aranıyor…', joinedN: (k: number) => `${k} oyuncu hazır`, hostWait: 'Kurucunun başlatması bekleniyor', startN: 'Yarışı başlat', offline: 'Online şu an kullanılamıyor.', offlineGo: 'Hızlı yarışa geç', you_: 'Sen', waiting: 'Diğerleri bekleniyor…', playerLeft: (n: string) => `${n} ayrıldı`,
  perf: 'Performans', style: 'Görünüm', factory: 'Fabrika', owned: 'Senin', preview: 'Ön izleme', pickLook: 'Denemek için dokun', buyLook: (p: string) => `Al · ${p}`,
  cats: { paint: 'Renk', finish: 'Boya tipi', rim: 'Jant', rimColor: 'Jant rengi', wing: 'Kanat', stripe: 'Şerit', stripeColor: 'Şerit rengi', tint: 'Cam filmi', plate: 'Plaka' },
  finishes: ['Metalik', 'Parlak', 'Mat'], rims: ['Fabrika', 'Örgü', 'Türbin', 'Geniş kol', 'Çift kol'], wings: ['Fabrika', 'Dudak', 'Alçak kanat', 'Yüksek kanat'], stripes: ['Yok', 'Çift şerit', 'Geniş şerit', 'Yan şerit', 'Sürücü şeridi'], tints: ['Fabrika', 'Siyah', 'Bronz', 'Mavi'],
  letters: 'Harfler', digits: 'Rakamlar', try: 'Dene', badPlate: '1–3 harf ve 1–4 rakam yaz',
  vsUp: (car: string, d: number, max: number) => `Bugün ${car} aracından ${d} güç ileride. Tam modifiyede ${max}.`,
  vsSame: (car: string, max: number) => `Bugün ${car} ile aynı güçte. Tam modifiyede ${max}.`,
  vsGrows: (car: string, d: number, max: number) => `Bugün ${car} aracından ${d} güç zayıf; tam modifiyede ${max} güç ileride.`,
  vsWeak: (car: string, d: number) => `Bugün ${car} aracından ${d} güç zayıf; tam modifiyede de geçmez.`,
};
const en: typeof tr = {
  place: 'Istanbul Garage', race: 'Race', tune: 'Tune', back: 'Garage', fleet: 'Collection', n: k => `${k} ${k === 1 ? 'car' : 'cars'}`, soon: 'Soon', paint: 'Paint', grade: 'Class',
  top: 'Top speed', sprint: '0–100 km/h', grip: 'Cornering', brake: 'Braking distance', s: 's', power: 'Power',
  money: 'Money', daily: 'Daily Race', streak: k => `Streak: ${k} ${k === 1 ? 'day' : 'days'}`, taken: 'Today’s prize collected', lent: car => `Car: ${car}`,
  mode: { circuit: 'Circuit', knockout: 'Knockout', duel: 'Duel', time: 'Time trial', drift: 'Drift', chase: 'Chase' }, rule: { circuit: 'First over the line.', knockout: 'Last place is out every lap.', duel: w => `One on one with ${w}. You have to win.`, time: t => `Alone: finish under ${t}.`, drift: p => `Slide for ${p} points and stay off the wall.`, chase: 'Shake the police: never get boxed in or stop.' },
  lost: 'You lost', missed: 'Targets missed', busted: 'Busted', escaped: 'Escaped', peak: p => `The bust meter reached ${p}% at most`, out: 'You are out', target: 'Targets', score: p => `Your score: ${p}`, newScore: p => `New best score: ${p}`, gapDuel: (w, s) => `${w} finished ${s} s ahead of you`, wonDuel: w => `${w} left behind`, fell: (lap, w) => `Lap ${lap}: ${w} out`, you: 'you',
  clear: 'Finish top three to collect', stars: 'Stars', settings: 'Settings',
  buy: p => `Buy · ${p}`, short: p => `${p} short`, ask: (name, p) => `Buy ${name} for ${p}?`, left: p => `Money left: ${p}`, yes: 'Buy', no: 'Cancel', joined: 'Now in your garage', tap: 'Tap to continue',
  upgrade: p => `Upgrade · ${p}`, maxed: 'Fully upgraded', level: k => `Level ${k}/5`, pick: 'Pick a part',
  races: 'Races', chapter: 'Chapter', laps: k => `${k} laps`, seconds: k => `${k} s`, rivals: 'Rival power', yours: 'Your power', easy: 'Easy', even: 'Even', hard: 'Hard', brutal: 'Very hard', purse: 'Win', best: 'Your best', go: 'Start',
  after: name => `Finish “${name}” in the top three first`, needStars: k => `${k} more ${k === 1 ? 'star' : 'stars'} needed`,
  won: 'You won', finished: n => `You finished ${ordinal(n)}`, earned: 'Prize', starsWon: k => (k ? `${k} new ${k === 1 ? 'star' : 'stars'}` : 'No new stars'), record: 'New best time', time: 'Your time',
  clean: k => `Third star: win and hit the wall no more than ${k} times`, newRace: name => `New race open: ${name}`, newCar: name => `You can now buy: ${name}`, next: 'Next race', retry: 'Race again',
  sound: 'Sound', music: 'Music', lang: 'Language', on: 'On', off: 'Off', credits: 'Credits', reset: 'Reset save', resetAsk: 'All your money, cars and stars will be deleted. This cannot be undone.', resetYes: 'Yes, delete', close: 'Close',
  haptics: 'Vibration', picture: 'Picture', auto: 'Auto', sharp: 'Sharp', saving: 'Saving', fps: 'Frame rate', camera: 'Camera', chase: 'Chase', far: 'Far', bonnet: 'Bonnet', size: 'Button size', small: 'Small', normal: 'Normal', large: 'Large', sides: 'Button sides', swapped: 'Swapped',
  howTitle: 'How to drive', howKeys: 'Steer ← →, throttle ↑, brake ↓, nitro space. Hit nitro on the start signal to launch.', howTouch: 'The car accelerates by itself. Steering on one side, brake and nitro on the other. Hit nitro on the start signal to launch.', howDrift: 'Turn into a bend, then tap brake: drifting fills the nitro.', start: 'Got it, race',
  loading: 'Loading', paused: 'Paused', padL: 'Left', padR: 'Right', padB: 'Brake', resume: 'Resume', restart: 'Restart', quit: 'Back to garage', night: 'night', sunset: 'sunset', day: 'day',
  menu: 'Menu', quitMenu: 'Back to menu', career: 'Career', go_on: n => `Continue · ${n}`, dailyRace: 'Daily race', quick: 'Quick race', quickSub: 'Place, hour, mode, laps', online: 'Online', onlineSub: '2–4 players', garage: 'Garage', allRaces: 'All races', levelShort: k => `Lv. ${k}`, noStreak: 'Start a streak',
  place_: 'Place', hour: 'Hour', modeL: 'Mode', lapsL: 'Laps', friendly: 'Friendly race: no prize, no stars',
  searching: 'Looking for players…', joinedN: k => `${k} ${k === 1 ? 'player' : 'players'} ready`, hostWait: 'Waiting for the host to start', startN: 'Start the race', offline: 'Online is not available right now.', offlineGo: 'Quick race instead', you_: 'You', waiting: 'Waiting for the others…', playerLeft: n => `${n} left`,
  perf: 'Performance', style: 'Styling', factory: 'Factory', owned: 'Yours', preview: 'Preview', pickLook: 'Tap to try it on', buyLook: p => `Buy · ${p}`,
  cats: { paint: 'Paint', finish: 'Finish', rim: 'Rims', rimColor: 'Rim colour', wing: 'Wing', stripe: 'Stripes', stripeColor: 'Stripe colour', tint: 'Glass', plate: 'Plate' },
  finishes: ['Metallic', 'Gloss', 'Matte'], rims: ['Factory', 'Lattice', 'Turbine', 'Five blade', 'Twin spoke'], wings: ['Factory', 'Lip', 'Low wing', 'Tall wing'], stripes: ['None', 'Twin', 'Wide', 'Side', 'Offset'], tints: ['Factory', 'Black', 'Bronze', 'Blue'],
  letters: 'Letters', digits: 'Digits', try: 'Try', badPlate: 'Type 1–3 letters and 1–4 digits',
  vsUp: (car, d, max) => `${d} power ahead of your ${car} today. ${max} fully tuned.`,
  vsSame: (car, max) => `Level with your ${car} today. ${max} fully tuned.`,
  vsGrows: (car, d, max) => `${d} power behind your ${car} today; ${max} ahead when fully tuned.`,
  vsWeak: (car, d) => `${d} power behind your ${car} today, and still not past it fully tuned.`,
};
export const T = TR ? tr : en;
