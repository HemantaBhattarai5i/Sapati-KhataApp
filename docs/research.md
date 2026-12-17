# Research notes — traditional Nepali lending, interest and the law

This document records the background used to choose the app's defaults. It is
not legal advice. The in-app About screen and the exported legal sheet carry
the same short summary.

## 1. The 24% annual convention

In much of rural Nepal a common rate is **24% per year**, quoted as
"Rs 2 per hundred per month" or **Rs 24,000 per Rs 1 lakh per year**.

| Principal | Annual interest at 24% | Per month (approx.) | Per day (365-day year) |
| --- | --- | --- | --- |
| Rs 10,000 | Rs 2,400 | Rs 200 | Rs 6.58 |
| Rs 1,00,000 | Rs 24,000 | Rs 2,000 | Rs 65.75 |
| Rs 5,00,000 | Rs 1,20,000 | Rs 10,000 | Rs 328.77 |

This matches the traditional monthly rule of thumb (2% per month on the
outstanding principal) while still being calculated on **actual days**, which
is fairer for part months and early repayment.

The app therefore defaults to:

- 24% annual simple interest,
- presets 12 / 18 / 24 / 36,
- actual days ÷ 365,
- no compounding,
- interest first, then principal when a payment arrives.

## 2. Why simple interest, not compound

Village *tamasuk* (तमसुक) loans are normally simple-interest loans: the
interest is settled periodically or at the end, and is not added back to the
principal. Compounding is the mechanism behind **meter interest** (मिटर
ब्याज), where the balance grows faster than the borrower can track. The app
deliberately refuses to compound so the displayed balance matches a written
paper calculation.

Muluki Civil Code 2074 §481 is understood to limit total interest to the
principal; the app offers that as an optional cap. When the cap is on, the
interest stops growing once it equals the principal.

## 3. Legal framework

- **Muluki Civil Code (मुलुकी देवानी संहिता), 2074** — sections 474–492 deal
  with loans, *tamasuk* and interest. Section 478 allows the parties to agree
  a rate; section 481 limits total interest against the principal; compound
  interest is generally prohibited in consumer/personal lending.
- **Money Lenders Act (मनी लेनदेन ऐन), 2025 BS (1978)** — a person who lends
  for profit must register with the local level (ward/municipality). Lending
  at high interest without registration is treated as illegal meter interest.
- **Nepal Rastra Bank** — publishes policy rates and financial-literacy
  material; commercial rates are far below village informal rates, which is
  why the app shows both the rate and the rupee-per-lakh explanation.

## 4. Traditional loan types seen in the research

| Nepali term | Meaning |
| --- | --- |
| कपाली (kapali) | Gold pledged as security |
| दृष्टि बन्धक (dristi bandhak) | Simple mortgage; property stays with borrower |
| भोग बन्धक (bhog bandhak) | Usufructuary mortgage; lender uses the property |
| लाखबन्धक (lakhabandhak) | Mortgage for a fixed sum |

The app records collateral as a simple category (land, house, gold, cheque,
guarantee, other) plus a free-text note, which is enough for a family ledger.

## 5. What a tamasuk should contain

The research sources consistently list: names and addresses of borrower and
lender; principal in figures and words; the agreed rate; the repayment date;
collateral; witnesses; and signatures or thumbprints. Registration or
certification at the ward office is recommended. The app's loan form mirrors
these fields, and the exported workbook keeps them together.

## 6. Meter interest warning signs

- 3–10% **per month**, quoted as if it were normal.
- Interest added to principal (compounding).
- Property papers held as pressure, with no written agreement.
- No receipt for payments.
- A balance that keeps growing even after large payments.

The app's design answers each: monthly-equivalent explanation, no
compounding, a collateral note instead of paper custody, payment receipts in
the ledger, and a running balance with interest/principal split.

## 7. Sources

- Nepal Law Commission — Muluki Civil Code 2074 (lawcommission.gov.np)
- Common Law Chambers — *Money Lending and Interest Rate Law in Nepal*
- Mijar Law Associates — *Tamasuk and Loan Agreement Rules*
- Alpine Law Associates — *Borrowing and Lending Law in Nepal*
- Nepal Rastra Bank — nrb.org.np (rates, directives, financial literacy)

## 8. Product decisions that follow from the research

1. **Nepali first, with English and Hindi** for family members who work in
   offices or across the border. Legal paragraphs stay in Nepali on purpose.
2. **Bikram Sambat input** with an optional Gregorian subtitle for banks and
   paperwork.
3. **Amount in words** on the form and in exports, because a tamasuk is
   validated in words as well as figures.
4. **24% default** and a one-line explanation in rupees per lakh, so the rate
   is understood rather than just typed.
5. **No compounding, ever**, with §481 as an explicit switch.
6. **Plain backup** (JSON) so a family can move the ledger to a new phone
   without a server.
