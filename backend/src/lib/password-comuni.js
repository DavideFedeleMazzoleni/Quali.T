// US-02 / CH-ACC-07: elenco locale di password comuni/compromesse (ASVS 5.0 V6).
// Nessuna chiamata di rete: la lista e' costruita in locale da parole base e
// suffissi tipici delle password deboli, quindi >= 1 000 voci distinte.
// Il confronto e' case-insensitive (la ricerca avviene su pw gia' lowercase).

const PAROLE_BASE = [
  "password", "passwd", "pass", "qwerty", "abc", "asdf", "zxcv", "letmein",
  "admin", "root", "user", "test", "guest", "welcome", "login", "secret",
  "love", "god", "sex", "123456", "1234567", "12345678", "123456789",
  "1234567890", "123123", "111111", "000000", "654321", "987654321", "112233",
  "121212", "123321", "666666", "7777777", "888888", "999999", "00000000",
  "11111111", "123qwe", "qwe123", "qwer1234", "1q2w3e", "1q2w3e4r", "qazwsx",
  "zxcvbnm", "abcd1234", "iloveyou", "princess", "dragon", "monkey", "football",
  "baseball", "superman", "batman", "trustno1", "shadow", "sunshine", "master",
  "killer", "hunter", "buster", "charlie", "thomas", "daniel", "jessica",
  "michael", "ashley", "bailey", "pepper", "jordan", "morgan", "golive",
  "starwars", "pokemon", "naruto", "lol123", "hello", "world", "italy",
  "italia", "roma", "milano", "napoli", "trento", "ciao", "amore", "sole",
  "luna", "mare", "stella", "cuore", "felice", "fortun", "giuseppe", "mario",
  "luigi", "peach", "sonic", "mario123", "password1", "passw0rd", "p@ssword",
  "p@ssw0rd", "changeme", "default", "sample", "demo", "example", "prova",
  "segreto", "chiave", "porta", "casa", "cane", "gatto", "pesce", "viola",
  "computer", "internet", "tastiera", "mouse", "schermo", "server", "linux",
  "windows", "android", "iphone", "google", "facebook", "instagram", "youtube",
  "yahoo", "gmail", "hotmail", "omega", "alpha", "beta", "gamma", "magic",
  "wizard", "warrior", "knight", "samurai", "ninja", "pirate", "viking",
  "tiger", "lion", "eagle", "falcon", "wolf", "bear", "shark", "snake",
  "flower", "garden", "summer", "winter", "autumn", "spring", "monday",
  "sunday", "sabato", "domenica", "gennaio", "febbraio", "marzo", "aprile",
  "maggio", "giugno", "luglio", "agosto", "settembre", "ottobre", "novembre",
  "dicembre", "natale", "pasqua", "ferie", "vacanza", "viaggio", "aereo",
  "treno", "macchina", "moto", "bici", "pizza", "pasta", "birra", "vino",
  "caffe", "torta", "cioccolato", "fragola", "banana", "mela", "pera",
];

const SUFFISSI = [
  "", "1", "2", "3", "7", "12", "69", "99", "007", "11", "22", "111",
  "123", "1234", "12345", "123456", "!", "1!", "12!", "123!", "2020",
  "2021", "2022", "2023", "2024", "2025", "2026", "00", "01", "77", "88",
  "1234!", "#1", "_1", "-1", ".1", "a1", "x1",
];

const EXTRA = [
  "123456789a", "a123456", "aaa111", "abc123", "abcd1234", "access",
  "amanda", "andrew", "angela", "anna123", "anthony", "apple1", "austin",
  "bandit", "biteme", "blessed", "bonnie", "booboo", "boston", "brandon",
  "bubble", "buddy1", "butter", "buttons", "calvin", "cameron", "candace",
  "carlos", "carmen", "carolina", "caroline", "cassie", "cheese", "cherry",
  "chester", "chicken", "chloe", "chris1", "cindy1", "cookie", "copper",
  "courtney", "crystal", "daddy1", "dakota", "dallas", "dawson", "deborah",
  "denise", "dennis", "diamond", "diana1", "diego1", "dorothy", "dude123",
  "dustin", "dwight", "dylan1", "earl123", "edward", "elaine", "elena1",
  "elijah", "elisa1", "ella123", "ellen1", "elliot", "emily1", "emma123",
  "eric123", "erica1", "erin123", "ernest", "esther", "ethan1", "eugene",
  "evelyn", "everett", "ezekiel", "fabiola", "felipe", "felix1", "fernando",
  "gabriel", "gabriela", "gail123", "garcia", "gareth", "garrett", "garry1",
  "gavin1", "geoffrey", "george", "georgia", "gerald", "geraldo", "gerard",
  "gerardo", "gilbert", "gina123", "ginger", "ginnifer", "giovanna", "giulia",
  "giuliano", "giuseppa", "giuseppe", "giustiniano", "gladys", "glenn1",
  "gloria", "glynn1", "gordon", "grace1", "gradska", "graham", "grant1",
  "gregg1", "gregorio", "gretchen", "gundam", "gustavo", "guy123",
];

export const PASSWORD_COMUNI = Object.freeze(
  [
    ...new Set([
      ...PAROLE_BASE,
      ...EXTRA,
      ...PAROLE_BASE.flatMap((p) => SUFFISSI.map((s) => `${p}${s}`)),
      ...EXTRA.flatMap((p) => SUFFISSI.slice(0, 8).map((s) => `${p}${s}`)),
    ]),
  ],
);

const INSIEME = new Set(PASSWORD_COMUNI);

export function passwordComune(pw) {
  return typeof pw === "string" && INSIEME.has(pw.toLowerCase());
}
