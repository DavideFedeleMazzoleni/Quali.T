#!/usr/bin/env python3
"""Rigenera lib/i18n/messages.dart e lib/core/seed.dart da /tmp/gen.json (vedi export_web_data.mjs)."""
import json, sys

j = json.load(open(sys.argv[1] if len(sys.argv) > 1 else '/tmp/gen.json'))
q = lambda s: '"' + s.replace('\\', '\\\\').replace('"', '\\"').replace('$', '\\$').replace('\n', '\\n') + '"'
lst = lambda a: '[' + ', '.join(q(x) for x in a) + ']'
hours = lambda h: '[' + ', '.join('[' + ', '.join('[' + q(a) + ', ' + q(b) + ']' for a, b in day) + ']' for day in h) + ']'

out = ["// GENERATO da tool/gen_dart.py (porting dei file i18n dell'app web). Non modificare a mano.\n\n",
       'const Map<String, Map<String, String>> kMessages = {\n']
for lang in ('it', 'en', 'de'):
    out.append(f"  '{lang}': {{\n")
    for k, v in j['msgs'][lang].items():
        out.append(f'    {q(k)}: {q(v)},\n')
    out.append('  },\n')
out.append('};\n')
open('lib/i18n/messages.dart', 'w').write(''.join(out))

s = j['seed']
o = ["import 'models.dart';\n\n// Dati dimostrativi (Trento). In produzione arrivano dalle API del backend.\n\n",
     'const List<String> kCategories = ' + lst(s['CATEGORIES']) + ';\n',
     'const List<String> kAllergens = ' + lst(s['ALLERGENS']) + ';\n\n',
     'const double kRatingBlockThreshold = 3;\nconst int kPickupGraceMinutes = 30;\n\nconst List<Place> kPlaces = [\n']
for p in s['PLACES']:
    o.append(f"  Place(id: {q(p['id'])}, label: {q(p['label'])}, lat: {p['lat']}, lng: {p['lng']}),\n")
o.append('];\n\nfinal Place kDefaultPlace = kPlaces.first;\n\nconst List<Shop> kShops = [\n')
for x in s['SHOPS']:
    o.append(f"  Shop(id: {q(x['id'])}, name: {q(x['name'])}, street: {q(x['street'])}, number: {q(x['number'])}, lat: {x['lat']}, lng: {x['lng']}, phone: {q(x['phone'])}, cover: {q(x['cover'])}, about: {q(x['about'])}, hours: {hours(x['hours'])}),\n")
o.append('];\n\nconst List<Product> kProducts = [\n')
for x in s['PRODUCTS']:
    o.append(f"  Product(id: {q(x['id'])}, shopId: {q(x['shopId'])}, name: {q(x['name'])}, category: {q(x['category'])}, price: {float(x['price'])}, unit: {q(x['unit'])}, qty: {x['qty']}, allergens: {lst(x['allergens'])}, tags: {lst(x['tags'])}, img: {q(x['img'])}),\n")
o.append('];\n\nconst List<Promotion> kPromotions = [\n')
for x in s['PROMOTIONS']:
    pid = q(x['productId']) if x['productId'] else 'null'
    o.append(f"  Promotion(id: {q(x['id'])}, shopId: {q(x['shopId'])}, productId: {pid}, type: {q(x['type'])}, value: {x['value']}, start: {x['start']}, end: {x['end']}),\n")
o.append('];\n\nconst List<SeedReview> kSeedReviews = [\n')
for x in s['REVIEWS']:
    o.append(f"  SeedReview(id: {q(x['id'])}, shopId: {q(x['shopId'])}, rating: {x['rating']}, text: {q(x['text'])}, daysAgo: {x['daysAgo']}, author: {q(x['author'])}),\n")
o.append('];\n')
open('lib/core/seed.dart', 'w').write(''.join(o))
print('ok')
