"""
Generates a synthetic (fake) general-insurance dataset with realistic data-quality problems.
Standard library only. Run:  python generate_data.py
Output: data/customers_raw.csv, data/policies.csv, data/claims_raw.csv
Seeded, so everyone who runs it gets the same data.
"""
import csv
import os
import random
from datetime import date, timedelta

random.seed(42)

N_CUSTOMERS = 5000
CITIES = {  # city: state
    "Mumbai": "Maharashtra", "Pune": "Maharashtra", "Thane": "Maharashtra", "Nagpur": "Maharashtra",
    "Nashik": "Maharashtra", "Delhi": "Delhi", "Bengaluru": "Karnataka", "Hyderabad": "Telangana",
    "Chennai": "Tamil Nadu", "Ahmedabad": "Gujarat", "Kolkata": "West Bengal", "Jaipur": "Rajasthan",
}
CITY_WEIGHTS = [20, 16, 8, 6, 4, 10, 10, 7, 6, 5, 4, 4]
FIRST = ["Aarav", "Vivaan", "Aditya", "Rohan", "Sanket", "Amit", "Rahul", "Sneha", "Priya", "Neha",
         "Pooja", "Anjali", "Kiran", "Vikram", "Meera", "Ishaan", "Kavya", "Nikhil", "Sagar", "Riya"]
LAST = ["Patil", "Deshmukh", "Sharma", "Verma", "Kulkarni", "Joshi", "Iyer", "Nair", "Reddy", "Gupta",
        "Shah", "Mehta", "Khan", "Singh", "Pawar", "More", "Jadhav", "Shinde", "Parab", "Naik"]

POLICY_TYPES = ["Motor", "Health", "Travel", "Home"]
POLICY_WEIGHTS = [45, 35, 12, 8]
CHANNELS = ["Agent", "Online", "Bancassurance", "Broker"]
CHANNEL_WEIGHTS = [35, 30, 20, 15]
PREMIUM_RANGE = {"Motor": (4000, 25000), "Health": (6000, 40000), "Travel": (800, 6000), "Home": (2500, 15000)}
SI_RANGE = {"Motor": (300000, 1500000), "Health": (300000, 2500000), "Travel": (100000, 1000000), "Home": (1000000, 8000000)}
CLAIM_TYPES = {
    "Motor": ["Own Damage", "Third Party", "Theft", "Accident"],
    "Health": ["Hospitalisation", "Day Care", "Critical Illness", "Maternity"],
    "Travel": ["Trip Cancellation", "Medical Emergency", "Baggage Loss"],
    "Home": ["Fire", "Water Damage", "Burglary"],
}
CLAIM_AMT_RANGE = {"Motor": (2000, 100000), "Health": (4000, 150000), "Travel": (1500, 45000), "Home": (5000, 220000)}
REJECTION_REASONS = ["Policy Lapsed", "Pre-existing Condition", "Documents Incomplete",
                     "Claim Not Covered", "Late Intimation", "Suspected Fraud"]
REJECTION_WEIGHTS = [20, 22, 25, 18, 10, 5]

DATA_START = date(2023, 1, 1)
DATA_END = date(2025, 12, 31)


def rand_date(a, b):
    return a + timedelta(days=random.randint(0, (b - a).days))


def messy_city(city):
    r = random.random()
    if r < 0.08:
        return city.upper()
    if r < 0.15:
        return city.lower()
    if r < 0.22:
        return " " + city + " "
    return city


def messy_status(s):
    r = random.random()
    if r < 0.06:
        return s.upper()
    if r < 0.12:
        return s.lower()
    if r < 0.16:
        return s + " "
    return s


# ---------------- customers ----------------
customers = []
city_names = list(CITIES.keys())
for cid in range(1, N_CUSTOMERS + 1):
    city = random.choices(city_names, CITY_WEIGHTS)[0]
    gender = random.choices(["Male", "Female", ""], [48, 49, 3])[0]
    age = random.randint(21, 70)
    join = rand_date(date(2020, 1, 1), date(2025, 6, 30))
    customers.append([
        f"C{cid:05d}", f"{random.choice(FIRST)} {random.choice(LAST)}", gender, age,
        messy_city(city), CITIES[city], join.isoformat(),
    ])
dupes = random.sample(customers, 60)  # exact duplicate customer rows
customers_raw = customers + dupes
random.shuffle(customers_raw)

# ---------------- policies ----------------
policies = []
pid = 1
for c in customers:
    for _ in range(random.choices([1, 2, 3], [65, 27, 8])[0]):
        ptype = random.choices(POLICY_TYPES, POLICY_WEIGHTS)[0]
        start = rand_date(DATA_START, DATA_END - timedelta(days=30))
        end = start + timedelta(days=364)
        lo, hi = PREMIUM_RANGE[ptype]
        slo, shi = SI_RANGE[ptype]
        policies.append([
            f"P{pid:06d}", c[0], ptype, start.isoformat(), end.isoformat(),
            round(random.randint(slo, shi), -3), random.randint(lo, hi),
            random.choices(CHANNELS, CHANNEL_WEIGHTS)[0],
        ])
        pid += 1

# ---------------- claims ----------------
claims = []
cl = 1
for p in policies:
    # older customers / health & motor claim a bit more
    claim_prob = {"Motor": 0.32, "Health": 0.30, "Travel": 0.12, "Home": 0.10}[p[2]]
    if random.random() < claim_prob:
        start = date.fromisoformat(p[3])
        end = min(date.fromisoformat(p[4]), DATA_END)
        if end <= start:
            continue
        claim_date = rand_date(start, end)
        ctype = random.choice(CLAIM_TYPES[p[2]])
        lo, hi = CLAIM_AMT_RANGE[p[2]]
        claimed = random.randint(lo, hi)
        # Only recent claims can still be pending; older ones are always decided
        if (DATA_END - claim_date).days <= 120:
            status = random.choices(["Settled", "Rejected", "Pending"], [55, 15, 30])[0]
        else:
            status = random.choices(["Settled", "Rejected"], [80, 20])[0]
        approved, settled_on, reason = "", "", ""
        if status == "Settled":
            approved = round(claimed * random.uniform(0.6, 1.0), 2)
            settled_on = (claim_date + timedelta(days=random.randint(5, 75))).isoformat()
            if date.fromisoformat(settled_on) > DATA_END:
                status, approved, settled_on = "Pending", "", ""
        elif status == "Rejected":
            approved = 0
            settled_on = (claim_date + timedelta(days=random.randint(3, 40))).isoformat()
            reason = random.choices(REJECTION_REASONS, REJECTION_WEIGHTS)[0]
        claims.append([
            f"CL{cl:06d}", p[0], claim_date.isoformat(), ctype, claimed,
            approved, messy_status(status), settled_on, reason,
        ])
        cl += 1
claim_dupes = random.sample(claims, 90)  # duplicate claim rows
claims_raw = claims + claim_dupes
random.shuffle(claims_raw)

# ---------------- write ----------------
os.makedirs("data", exist_ok=True)
def write(name, header, rows):
    with open(f"data/{name}", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(header)
        w.writerows(rows)
    print(f"{name}: {len(rows)} rows")


write("customers_raw.csv", ["customer_id", "customer_name", "gender", "age", "city", "state", "join_date"], customers_raw)
write("policies.csv", ["policy_id", "customer_id", "policy_type", "start_date", "end_date", "sum_insured", "annual_premium", "channel"], policies)
write("claims_raw.csv", ["claim_id", "policy_id", "claim_date", "claim_type", "claimed_amount", "approved_amount", "status", "settlement_date", "rejection_reason"], claims_raw)
