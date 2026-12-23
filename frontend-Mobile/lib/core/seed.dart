import 'models.dart';

// Dati dimostrativi (Trento). In produzione arrivano dalle API del backend.

const List<String> kCategories = [
  "meat",
  "veg",
  "pasta",
  "dairy",
  "bakery",
  "sweets",
  "pantry"
];
const List<String> kAllergens = [
  "gluten",
  "milk",
  "eggs",
  "nuts",
  "soy",
  "celery"
];

const double kRatingBlockThreshold = 3;
const int kPickupGraceMinutes = 30;

const List<Place> kPlaces = [
  Place(
      id: "sommarive",
      label: "Via Sommarive, 5, Trento TN",
      lat: 46.0671,
      lng: 11.1502),
  Place(
      id: "duomo",
      label: "Piazza Duomo, Trento TN",
      lat: 46.0674,
      lng: 11.1216),
  Place(
      id: "stazione",
      label: "Stazione FS, Trento TN",
      lat: 46.0716,
      lng: 11.1189),
  Place(
      id: "dante",
      label: "Piazza Dante, Trento TN",
      lat: 46.0713,
      lng: 11.1196),
  Place(
      id: "buonarroti",
      label: "Corso Buonarroti, Trento TN",
      lat: 46.0689,
      lng: 11.1165),
  Place(id: "verdi", label: "Via Verdi, Trento TN", lat: 46.0679, lng: 11.118),
  Place(
      id: "piedicastello",
      label: "Piedicastello, Trento TN",
      lat: 46.0732,
      lng: 11.1189),
];

final Place kDefaultPlace = kPlaces.first;

const List<Shop> kShops = [
  Shop(
      id: "s1",
      name: "Macelleria Rossi",
      street: "Via Virgilio Inama",
      number: "5",
      lat: 46.0732,
      lng: 11.1189,
      phone: "+39 0461 234567",
      cover: "market",
      about: "Carni locali e salumi artigianali dal 1974.",
      hours: [
        [
          ["08:00", "12:30"],
          ["15:30", "19:30"]
        ],
        [
          ["08:00", "12:30"],
          ["15:30", "19:30"]
        ],
        [
          ["08:00", "12:30"],
          ["15:30", "19:30"]
        ],
        [
          ["08:00", "12:30"],
          ["15:30", "19:30"]
        ],
        [
          ["08:00", "12:30"],
          ["15:30", "19:30"]
        ],
        [
          ["08:00", "13:00"]
        ],
        []
      ]),
  Shop(
      id: "s2",
      name: "Frutta & Verdura Verdi",
      street: "Via Sommarive",
      number: "12",
      lat: 46.0668,
      lng: 11.1495,
      phone: "+39 0461 881122",
      cover: "landscape",
      about: "Ortaggi e frutta di stagione da produttori del Trentino.",
      hours: [
        [
          ["07:30", "13:00"],
          ["15:30", "19:00"]
        ],
        [
          ["07:30", "13:00"],
          ["15:30", "19:00"]
        ],
        [
          ["07:30", "13:00"],
          ["15:30", "19:00"]
        ],
        [
          ["07:30", "13:00"],
          ["15:30", "19:00"]
        ],
        [
          ["07:30", "13:00"],
          ["15:30", "19:00"]
        ],
        [
          ["07:30", "13:00"]
        ],
        []
      ]),
  Shop(
      id: "s3",
      name: "Panificio del Corso",
      street: "Corso Italia",
      number: "12",
      lat: 46.0641,
      lng: 11.1196,
      phone: "+39 0461 220330",
      cover: "fruit",
      about: "Pane a lievitazione naturale e dolci della tradizione.",
      hours: [
        [
          ["06:30", "19:30"]
        ],
        [
          ["06:30", "19:30"]
        ],
        [
          ["06:30", "19:30"]
        ],
        [
          ["06:30", "19:30"]
        ],
        [
          ["06:30", "19:30"]
        ],
        [
          ["06:30", "13:00"]
        ],
        [
          ["07:00", "12:00"]
        ]
      ]),
  Shop(
      id: "s4",
      name: "Bottega del Caffè",
      street: "Via Roma",
      number: "3",
      lat: 46.0678,
      lng: 11.1226,
      phone: "+39 0461 260901",
      cover: "market",
      about: "Caffè in grani tostato a Trento, tè e cioccolato.",
      hours: [
        [
          ["08:00", "19:00"]
        ],
        [
          ["08:00", "19:00"]
        ],
        [
          ["08:00", "19:00"]
        ],
        [
          ["08:00", "19:00"]
        ],
        [
          ["08:00", "19:00"]
        ],
        [
          ["08:00", "19:00"]
        ],
        []
      ]),
  Shop(
      id: "s5",
      name: "Caseificio Malga Bondone",
      street: "Via San Pietro",
      number: "8",
      lat: 46.0689,
      lng: 11.1209,
      phone: "+39 0461 984455",
      cover: "landscape",
      about: "Latte, burro e formaggi di malga.",
      hours: [
        [
          ["08:30", "12:30"],
          ["16:00", "19:00"]
        ],
        [
          ["08:30", "12:30"],
          ["16:00", "19:00"]
        ],
        [
          ["08:30", "12:30"],
          ["16:00", "19:00"]
        ],
        [
          ["08:30", "12:30"],
          ["16:00", "19:00"]
        ],
        [
          ["08:30", "12:30"],
          ["16:00", "19:00"]
        ],
        [
          ["08:30", "12:30"]
        ],
        []
      ]),
  Shop(
      id: "s6",
      name: "Mielificio delle Dolomiti",
      street: "Via Santa Croce",
      number: "22",
      lat: 46.0676,
      lng: 11.1215,
      phone: "+39 0461 301245",
      cover: "fruit",
      about: "Miele di montagna, propoli e confetture.",
      hours: [
        [
          ["09:00", "12:30"],
          ["15:30", "19:00"]
        ],
        [
          ["09:00", "12:30"],
          ["15:30", "19:00"]
        ],
        [
          ["09:00", "12:30"],
          ["15:30", "19:00"]
        ],
        [
          ["09:00", "12:30"],
          ["15:30", "19:00"]
        ],
        [
          ["09:00", "12:30"],
          ["15:30", "19:00"]
        ],
        [
          ["09:00", "12:30"]
        ],
        []
      ]),
  Shop(
      id: "s7",
      name: "Pastificio di Nonna Ada",
      street: "Via Oss Mazzurana",
      number: "14",
      lat: 46.0675,
      lng: 11.1232,
      phone: "+39 0461 232090",
      cover: "market",
      about: "Pasta fresca e ripiena fatta ogni mattina.",
      hours: [
        [
          ["08:30", "13:00"],
          ["16:00", "19:30"]
        ],
        [
          ["08:30", "13:00"],
          ["16:00", "19:30"]
        ],
        [
          ["08:30", "13:00"],
          ["16:00", "19:30"]
        ],
        [
          ["08:30", "13:00"],
          ["16:00", "19:30"]
        ],
        [
          ["08:30", "13:00"],
          ["16:00", "19:30"]
        ],
        [
          ["08:30", "13:00"]
        ],
        []
      ]),
  Shop(
      id: "s8",
      name: "Banco dei Produttori",
      street: "Piazza Dante",
      number: "s.n.",
      lat: 46.0713,
      lng: 11.1196,
      phone: "+39 0461 884400",
      cover: "landscape",
      about: "Banco itinerante: ogni giorno di mercato in una piazza diversa. Pezzi limitati.",
      hours: [
        [],
        [],
        [
          ["07:30", "13:00"]
        ],
        [],
        [
          ["07:30", "13:00"]
        ],
        [
          ["07:30", "13:30"]
        ],
        []
      ],
      stops: {
        2: Stop("Piazza Dante, Trento TN", 46.0713, 11.1196),
        4: Stop("Piazza Vittoria, Trento TN", 46.0697, 11.1236),
        5: Stop("Piazza Fiera, Trento TN", 46.0652, 11.1222),
      }),
  Shop(
      id: "s9",
      name: "Orto Bio Povo",
      street: "Via alla Cascata",
      number: "40",
      lat: 46.0662,
      lng: 11.1517,
      phone: "+39 0461 810077",
      cover: "fruit",
      about: "Verdura biologica a km zero, a due passi dall’università.",
      hours: [
        [
          ["08:00", "12:30"],
          ["15:00", "18:30"]
        ],
        [
          ["08:00", "12:30"],
          ["15:00", "18:30"]
        ],
        [
          ["08:00", "12:30"],
          ["15:00", "18:30"]
        ],
        [
          ["08:00", "12:30"],
          ["15:00", "18:30"]
        ],
        [
          ["08:00", "12:30"],
          ["15:00", "18:30"]
        ],
        [
          ["08:00", "12:30"]
        ],
        []
      ]),
];

const List<Product> kProducts = [
  Product(
      id: "p1",
      shopId: "s1",
      name: "Macinato di manzo",
      category: "meat",
      price: 12.5,
      unit: "kg",
      qty: 14,
      allergens: [],
      tags: ["carne", "manzo"],
      img: "assets/images/products/macinato.jpg"),
  Product(
      id: "p2",
      shopId: "s1",
      name: "Salsiccia luganega",
      category: "meat",
      price: 11.2,
      unit: "kg",
      qty: 9,
      allergens: [],
      tags: ["carne", "maiale"],
      img: "assets/images/products/luganega.jpg"),
  Product(
      id: "p3",
      shopId: "s1",
      name: "Speck del Trentino",
      category: "meat",
      price: 24.0,
      unit: "kg",
      qty: 6,
      allergens: [],
      tags: ["salumi", "speck"],
      img: "assets/images/products/speck.jpg"),
  Product(
      id: "p4",
      shopId: "s1",
      name: "Tagliata di vitello",
      category: "meat",
      price: 18.9,
      unit: "kg",
      qty: 5,
      allergens: [],
      tags: ["carne", "vitello"],
      img: "assets/images/products/vitello.jpg"),
  Product(
      id: "p5",
      shopId: "s2",
      name: "Peperoni misti",
      category: "veg",
      price: 4.8,
      unit: "kg",
      qty: 25,
      allergens: [],
      tags: ["verdura", "estate"],
      img: "assets/images/products/peperoni.jpg"),
  Product(
      id: "p6",
      shopId: "s2",
      name: "Mele Val di Non",
      category: "veg",
      price: 2.6,
      unit: "kg",
      qty: 40,
      allergens: [],
      tags: ["frutta", "mele"],
      img: "assets/images/products/mele.jpg"),
  Product(
      id: "p7",
      shopId: "s2",
      name: "Radicchio di stagione",
      category: "veg",
      price: 3.9,
      unit: "kg",
      qty: 12,
      allergens: [],
      tags: ["verdura", "inverno"],
      img: "assets/images/products/radicchio.jpg"),
  Product(
      id: "p8",
      shopId: "s2",
      name: "Patate di montagna",
      category: "veg",
      price: 1.9,
      unit: "kg",
      qty: 60,
      allergens: [],
      tags: ["verdura", "patate"],
      img: "assets/images/products/patate.jpg"),
  Product(
      id: "p9",
      shopId: "s3",
      name: "Pane integrale",
      category: "bakery",
      price: 4.2,
      unit: "kg",
      qty: 18,
      allergens: ["gluten"],
      tags: ["pane", "integrale"],
      img: "assets/images/products/paneIntegrale.jpg"),
  Product(
      id: "p10",
      shopId: "s3",
      name: "Strudel di mele",
      category: "sweets",
      price: 3.5,
      unit: "pz",
      qty: 10,
      allergens: ["gluten", "eggs", "nuts"],
      tags: ["dolce", "strudel"],
      img: "assets/images/products/mele.jpg"),
  Product(
      id: "p11",
      shopId: "s3",
      name: "Focaccia alle olive",
      category: "bakery",
      price: 9.5,
      unit: "kg",
      qty: 8,
      allergens: ["gluten"],
      tags: ["pane", "olive"],
      img: "assets/images/products/focaccia.jpg"),
  Product(
      id: "p12",
      shopId: "s3",
      name: "Grissini artigianali",
      category: "bakery",
      price: 6.9,
      unit: "kg",
      qty: 14,
      allergens: ["gluten"],
      tags: ["pane"],
      img: "assets/images/products/grissini.jpg"),
  Product(
      id: "p13",
      shopId: "s4",
      name: "Caffè in grani 250 g",
      category: "pantry",
      price: 7.9,
      unit: "pz",
      qty: 22,
      allergens: [],
      tags: ["caffè"],
      img: "assets/images/products/caffe.jpg"),
  Product(
      id: "p14",
      shopId: "s4",
      name: "Cioccolato fondente 70%",
      category: "sweets",
      price: 4.5,
      unit: "pz",
      qty: 30,
      allergens: ["milk", "soy"],
      tags: ["cioccolato"],
      img: "assets/images/products/cioccolato.jpg"),
  Product(
      id: "p15",
      shopId: "s4",
      name: "Infuso alle erbe di montagna",
      category: "pantry",
      price: 5.6,
      unit: "pz",
      qty: 16,
      allergens: [],
      tags: ["tè", "erbe"],
      img: "assets/images/products/infuso.jpg"),
  Product(
      id: "p16",
      shopId: "s5",
      name: "Latte fresco vaccino",
      category: "dairy",
      price: 1.8,
      unit: "l",
      qty: 30,
      allergens: ["milk"],
      tags: ["latte"],
      img: "assets/images/products/lattebio.jpg"),
  Product(
      id: "p17",
      shopId: "s5",
      name: "Formaggio Casolét",
      category: "dairy",
      price: 19.5,
      unit: "kg",
      qty: 7,
      allergens: ["milk"],
      tags: ["formaggio"],
      img: "assets/images/products/formaggio.jpg"),
  Product(
      id: "p18",
      shopId: "s5",
      name: "Burro di malga",
      category: "dairy",
      price: 13.8,
      unit: "kg",
      qty: 9,
      allergens: ["milk"],
      tags: ["burro"],
      img: "assets/images/products/burro.jpg"),
  Product(
      id: "p19",
      shopId: "s5",
      name: "Latte senza lattosio",
      category: "dairy",
      price: 2.2,
      unit: "l",
      qty: 12,
      allergens: ["milk"],
      tags: ["latte", "senza lattosio"],
      img: "assets/images/products/Lattesenzalattosio.jpg"),
  Product(
      id: "p20",
      shopId: "s6",
      name: "Miele di castagno",
      category: "pantry",
      price: 8.5,
      unit: "pz",
      qty: 15,
      allergens: [],
      tags: ["miele"],
      img: "assets/images/products/mieleC.jpg"),
  Product(
      id: "p21",
      shopId: "s6",
      name: "Confettura di mirtilli",
      category: "sweets",
      price: 5.5,
      unit: "pz",
      qty: 11,
      allergens: [],
      tags: ["confettura"],
      img: "assets/images/products/marmellatamirtilli.jpg"),
  Product(
      id: "p22",
      shopId: "s6",
      name: "Miele di rododendro",
      category: "pantry",
      price: 9.8,
      unit: "pz",
      qty: 4,
      allergens: [],
      tags: ["miele"],
      img: "assets/images/products/mieleF.jpg"),
  Product(
      id: "p23",
      shopId: "s7",
      name: "Farfalle fresche",
      category: "pasta",
      price: 6.8,
      unit: "kg",
      qty: 14,
      allergens: ["gluten", "eggs"],
      tags: ["pasta fresca"],
      img: "assets/images/products/farfalle.jpg"),
  Product(
      id: "p24",
      shopId: "s7",
      name: "Tortelloni ricotta e spinaci",
      category: "pasta",
      price: 12.5,
      unit: "kg",
      qty: 8,
      allergens: ["gluten", "eggs", "milk"],
      tags: ["pasta fresca", "ripiena"],
      img: "assets/images/products/tortellini.jpg"),
  Product(
      id: "p25",
      shopId: "s7",
      name: "Canederli allo speck",
      category: "pasta",
      price: 9.9,
      unit: "kg",
      qty: 10,
      allergens: ["gluten", "eggs", "milk", "celery"],
      tags: ["tipico"],
      img: "assets/images/products/canederli.jpg"),
  Product(
      id: "p26",
      shopId: "s8",
      name: "Ceci del Trentino",
      category: "pantry",
      price: 4.4,
      unit: "kg",
      qty: 6,
      allergens: [],
      tags: ["legumi", "ceci"],
      img: "assets/images/products/ceci.jpg"),
  Product(
      id: "p27",
      shopId: "s8",
      name: "Feta di capra",
      category: "dairy",
      price: 15.0,
      unit: "kg",
      qty: 3,
      allergens: ["milk"],
      tags: ["formaggio", "capra"],
      img: "assets/images/products/feta.jpg"),
  Product(
      id: "p28",
      shopId: "s8",
      name: "Olio extravergine del Garda",
      category: "pantry",
      price: 13.5,
      unit: "pz",
      qty: 7,
      allergens: [],
      tags: ["olio"],
      img: "assets/images/products/olio.jpg"),
  Product(
      id: "p29",
      shopId: "s9",
      name: "Zucca bio",
      category: "veg",
      price: 2.9,
      unit: "kg",
      qty: 20,
      allergens: [],
      tags: ["verdura", "bio"],
      img: "assets/images/products/zucca.jpg"),
  Product(
      id: "p30",
      shopId: "s9",
      name: "Insalata mista bio",
      category: "veg",
      price: 5.2,
      unit: "kg",
      qty: 9,
      allergens: [],
      tags: ["verdura", "bio"],
      img: "assets/images/products/insalata.jpg"),
  Product(
      id: "p31",
      shopId: "s9",
      name: "Pasta di farro bio",
      category: "pasta",
      price: 3.6,
      unit: "pz",
      qty: 24,
      allergens: ["gluten"],
      tags: ["pasta", "bio"],
      img: "assets/images/products/pastaIntegrale.jpg"),
];

const List<Promotion> kPromotions = [
  Promotion(
      id: "o1",
      shopId: "s1",
      productId: "p1",
      type: "percent",
      value: 20,
      start: -3,
      end: 6),
  Promotion(
      id: "o2",
      shopId: "s2",
      productId: "p5",
      type: "bogo",
      value: 0,
      start: -1,
      end: 4),
  Promotion(
      id: "o3",
      shopId: "s3",
      productId: null,
      type: "loyalty",
      value: 10,
      start: -10,
      end: 1),
  Promotion(
      id: "o4",
      shopId: "s6",
      productId: "p20",
      type: "percent",
      value: 10,
      start: 0,
      end: 14),
  Promotion(
      id: "o5",
      shopId: "s7",
      productId: "p23",
      type: "bogo",
      value: 0,
      start: -2,
      end: 9),
  Promotion(
      id: "o6",
      shopId: "s5",
      productId: "p17",
      type: "percent",
      value: 15,
      start: -1,
      end: 2),
];

const List<SeedReview> kSeedReviews = [
  SeedReview(
      id: "r1",
      shopId: "s1",
      rating: 5,
      text: "Carne eccellente e personale gentile.",
      daysAgo: 5,
      author: "M."),
  SeedReview(
      id: "r2",
      shopId: "s1",
      rating: 4,
      text: "Ritiro rapido, un po’ di attesa al banco.",
      daysAgo: 12,
      author: "L."),
  SeedReview(
      id: "r3",
      shopId: "s2",
      rating: 5,
      text: "Verdura freschissima, prezzi onesti.",
      daysAgo: 3,
      author: "G."),
  SeedReview(
      id: "r4",
      shopId: "s3",
      rating: 5,
      text: "Il miglior pane integrale della città.",
      daysAgo: 8,
      author: "A."),
  SeedReview(
      id: "r5",
      shopId: "s3",
      rating: 3,
      text: "Lo sconto fedeltà non è stato applicato.",
      daysAgo: 20,
      author: "S."),
  SeedReview(
      id: "r6",
      shopId: "s5",
      rating: 5,
      text: "Formaggi di malga stupendi.",
      daysAgo: 2,
      author: "C."),
  SeedReview(
      id: "r7",
      shopId: "s7",
      rating: 4,
      text: "Pasta fresca ottima, consigliati i tortelloni.",
      daysAgo: 6,
      author: "F."),
  SeedReview(
      id: "r8",
      shopId: "s9",
      rating: 5,
      text: "Biologico vero e a due passi da casa.",
      daysAgo: 1,
      author: "E."),
];
