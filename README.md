 Empowering the invisible workforce with blockchain-based micro-identity and income verification

## 🌟 Overview

The Shadow Economies platform provides informal workers (street vendors, artisans, casual laborers) with a decentralized system to:

- 📝 **Track work history** immutably on the blockchain
- 🏦 **Build portable micro-pensions** through automatic contributions  
- 🔍 **Create verifiable income records** for microloans and financial services
- ⭐ **Establish reputation scores** based on work consistency and client ratings

## 🚀 Features

### 👷 Worker Registration & Identity
- Register with name and work type
- Unique blockchain-based identity
- Active/inactive status management

### 📊 Work Logging System
- Record earnings, hours worked, and client ratings
- Automatic pension contributions (5% default rate)
- Immutable work history storage
- Real-time reputation scoring

### 💰 Micro-Pension System
- Automatic pension deductions from earnings
- Manual pension contributions
- Secure withdrawal system with reason tracking
- Transparent balance management

### 🔒 Income Verification for Lenders
- Generate verifiable income reports for any time period
- Calculate loan eligibility scores
- Provide reputation and consistency metrics
- Enable access to formal financial services

### 🤝 Worker Referral Program
- Refer new workers and earn pension bonuses
- Automatic bonus distribution on first work log
- Incentivize community growth and engagement
- Seamless integration with existing pension system

### 🏆 Skill Endorsement System
- Workers can endorse specific skills of other workers
- Build verifiable skill portfolios beyond work types
- Admin verification for credibility
- Enhance professional profiles for better opportunities
- Support skill-based networking and job matching

## 🛠️ Usage Instructions

### Register as a Worker
```clarity
(contract-call? .shadow-economies register-worker "John Doe" "Street Vendor")
```

### Log Work Session
```clarity
(contract-call? .shadow-economies log-work u5000 u8 u85)
;; Parameters: earnings (microSTX), hours worked, client rating (1-100)
```

### Check Worker Information
```clarity
(contract-call? .shadow-economies get-worker-by-principal 'SP1234...)
```

### Request Income Verification
```clarity
(contract-call? .shadow-economies request-income-verification u1 u6)
;; Parameters: worker-id, months of history
```

### Withdraw from Pension
```clarity
(contract-call? .shadow-economies withdraw-pension u1000 "Emergency medical expenses")
```

### Add Manual Pension Contribution
```clarity
(contract-call? .shadow-economies add-manual-pension-contribution u500)
```

### Refer Another Worker
```clarity
(contract-call? .shadow-economies refer-worker u1)
;; Parameters: referrer-worker-id
```

### Endorse a Skill
```clarity
(contract-call? .shadow-economies endorse-skill u2 "Carpentry")
;; Parameters: endorsee-worker-id, skill-name
```

## 📈 Key Functions

### 📋 Read-Only Functions
- `get-worker(worker-id)` - Get worker details
- `get-worker-by-principal(principal)` - Find worker by address
- `get-worker-income-summary(worker-id, months)` - Income statistics
- `verify-income-for-lender(worker-id, lender, months)` - Lender verification
- `get-worker-reputation-score(worker-id)` - Reputation metrics
- `get-worker-stats-for-loan(worker-id, months)` - Loan eligibility data
- `get-skill-endorsements(worker-id)` - Get worker's skill endorsements

### ✍️ Public Functions
- `register-worker(name, work-type)` - Register new worker
- `log-work(earnings, hours, rating)` - Record work session
- `withdraw-pension(amount, reason)` - Withdraw pension funds
- `add-manual-pension-contribution(amount)` - Add to pension
- `request-income-verification(worker-id, months)` - Generate income proof
- `refer-worker(referrer-id)` - Link to a referrer for bonus eligibility
- `endorse-skill(endorsee-id, skill)` - Endorse a worker's skill

### 🔐 Admin Functions
- `update-worker-status(worker-id, active)` - Enable/disable worker
- `set-pension-rate(rate)` - Adjust pension contribution rate
- `toggle-contract(enabled)` - Enable/disable contract
- `verify-work-log(log-id)` - Verify work entries
- `verify-skill-endorsement(endorser-id, endorsee-id, skill)` - Verify skill endorsements

## 🏆 Reputation System

Workers build reputation through:
- ⭐ **Client ratings** (1-100 scale)
- 🎯 **Work consistency** (number of sessions)
- 💵 **Earnings tier** (total lifetime earnings)
- 🏅 **Combined reputation score** for loan eligibility

## 🛡️ Security Features

- ✅ Contract owner controls and emergency stops
- 🔐 Principal-based access control
- 📊 Input validation for all parameters
- 🚫 Protection against duplicate registrations
- 💸 Sufficient balance checks for withdrawals

## 🔧 Technical Details

- **Language**: Clarity Smart Contract
- **Platform**: Stacks Blockchain
- **Pension Rate**: 5% of earnings (configurable)
- **Data Storage**: Immutable work logs and pension records
- **Access Control**: Principal-based authentication

## 🎯 Use Cases

### For Workers 👷‍♀️
- Build credit history without traditional banking
- Accumulate retirement savings automatically
- Prove income for loan applications
- Establish professional reputation

### For Lenders 🏦
- Verify borrower income and work history
- Access reputation and consistency metrics
- Make informed lending decisions
- Reduce default risk through data-driven insights

### For Employers 🤝
- Access worker reputation scores
- Verify work history and ratings
- Make hiring decisions based on track record
- Support workforce development

## 📝 Contract Deployment

1. Deploy using Clarinet CLI
2. Set appropriate pension rate (default 5%)
3. Enable contract for worker registrations
4. Monitor and verify work logs as needed

## 🤝 Contributing

Built for the informal economy - empowering millions of workers worldwide with blockchain technology.
