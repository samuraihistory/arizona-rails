# Baby Gauge pre-check (December 2026)

Claude read every source cited by the eight Baby Gauge entries and compared each claim with what the source actually says. **This is not verification.** Nothing is marked verified; that is still Steven's call. Where a source contradicted the text or nothing supported it, the text was changed or the claim was removed. Each entry's details are in its `precheck` field (shown on the fact-check sheet, not in the game).

Two sources that wouldn't load earlier were read directly:
- the USGS flood report: H. W. Hjalmarson, WRI 85-4225-B, 1990
- the Utah newspaper item: *Eureka Reporter*, December 8, 1905, p. 7

One page still wouldn't load: the SAH Archipedia depot page (403).

## Changes made to the game text

| Entry | Claim before | What the sources say | Now |
|---|---|---|---|
| Arizona's First Little Railroad | (no change) | 1879, 20-inch gauge and "first narrow gauge railroad in Arizona" are all in Wikipedia; gravity down and mules up are in Arizona Highways (1961) and the Daily Star (2020) | Unchanged. Sources disagree on where the first engine came from: a Porter from Pittsburgh (AH) or "from La Junta" (Star) |
| The Longfellow Mine | copper found "around 1870" | 1871 (Star), 1872 (TJMHC, Wikipedia list) | "early 1870s" |
| | Metcalfs "sold control" | "$10,000 for majority interests" (TJMHC) | "sold a majority interest" |
| | "Lesinsky's family formed" the company | incorporated by Henry and Charles Lesinsky, Goulding and Abraham (Star) | "Henry and Charles Lesinsky and their partners" |
| | smelter was "the start of the town" | town founded 1873, smelter 1874 | "at the new town of Clifton" |
| Fuel for the Furnaces | burros packed "wood and ore" | ore only (AH) | "ore" |
| | coal and coke came by rail later | no source | removed |
| | "changed the land" | no source | **kept, needs a source or cut** |
| Mules, Burros and the Men | Mexican workers paid less "from the start" | ASU page: wage discrimination by 1915 | "for decades"; **needs a primary source for 1880–1900** |
| | "hard and dangerous" for the mule drivers | no source | removed |
| | (new) | Chinese laborers from San Francisco built the line (AH 1961) | added; **find a primary source** |
| A Homeland at War | "wars ended in 1886 when Geronimo and Naiche's band surrendered" | NPS: final surrender September 5, 1886; Naiche not named | "In September 1886, Geronimo's band made its final surrender" |
| | sent "as prisoners of war" | NPS: "exiled" | "exiled" |
| | "not freed until 1913" | NPS: in 1913 about 130 "were permitted to move onto the Mescalero Reservation" | now says exactly that. **This corrects my earlier report, which said the NPS page confirmed "freed in 1913." It doesn't say that.** |
| | lived here "for generations" | no source | removed |
| Scottish Money | sold "to the Arizona Copper Company" in 1882 | 1882 in three sources. But the Star says the sale went through Frank Underwood of Kansas City, and AH says the company took over in 1883 | "sold ... which soon belonged to"; **pick a version** |
| | company "built a line to Lordsburg" | it owned the A&NM Railway (UA finding aid) and widened it in 1901 (AH) | "owned the Arizona and New Mexico Railway to ... Lordsburg" |
| Life along Chase Creek | "starting in the 1870s" | 1873 | "starting in 1873" |
| | houses, stores and saloons beside the railroad | Town of Clifton page describes the street in 1913 | stores, restaurants and saloons; **this is 1913, later than the era** |
| | "many families Mexican and Mexican American" | only "most of the Catholic families in Clifton were Mexican" (1904) | **kept, needs a census or primary source** |
| | "brick and stone buildings" today | "some of the remaining historic buildings"; the museum | "some of its historic buildings and the Greenlee County Historical Museum" |
| When the Creek Rises | "usually a trickle" | no source; USGS says summer thunderstorms cause flash floods | "Summer thunderstorms can send flash floods" |
| | washouts "more than once" (vague) | USGS: June 9, 1903 tailings dam broke, at least 13 dead. *Eureka Reporter*, Dec 8, 1905: railroad between Clifton and Metcalf washed out, smelter damaged | both events named with dates |

## Still for Steven

1. **Read the changed text** in the game or in `data/history/baby_*.json`. Then run `python3 tools/fact_check_sheet.py` and tick claims on the sheet.
2. **Decide:**
   - **Freudenthal's first name:** TJMHC says "Julius"; AH says "S. J. (Sammy)" was Lesinsky's partner.
   - **The 1882 sale:** the Lesinskys sold to the Arizona Copper Company directly, or through Underwood?
   - **"Changed the land" (mesquite):** find a source or cut it.
3. **Primary sources still needed:**
   - the dual wage before 1900
   - Chinese laborers building the line
   - Clifton's Mexican families in the 1880s and 1890s
   - the 1905 washout in an Arizona paper. The Utah item is a wire story; its OCR reads "colorado railroad," almost certainly "Coronado."
4. **The Apache entry:** still needs tribal review before release.
   - One source (Legends of America) calls Clifton Geronimo's birthplace. It is not used, because other accounts differ.
   - The Grant County Beat essay is one descendant's view, not a reference source.
5. **Photos:** captions and rights were checked against the Library of Congress pages when the photos were added, not in this pass.
