//
//  ReadMe.MD
//  CryptoHolder
//
//  Created by Weeraphot Bumbaugh on 9/30/25.
//
Endpoints: I’m calling GET /v1/getCryptoList with optional symbol and resultset_size query params. The API key sits in Info.plist as FREECRYPTO_API_KEY and I send it on every request via the Authorization: Bearer <token> header. Import/merge rule: symbol is the unique id — update rows by symbol and only append when it’s new to avoid dupes.
