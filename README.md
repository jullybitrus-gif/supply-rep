
SupplyRep is a transparent, blockchain-based reputation scoring system for manufacturers and suppliers in supply chains. It enables participants to rate and review manufacturers, creating an immutable record of performance and reliability.

## Features

- **Manufacturer Registration**: Manufacturers can register themselves on-chain with basic profile information
- **Rating System**: Authorized raters can submit ratings (1-5 stars) with comments
- **Reputation Scores**: Automatic calculation of average reputation scores based on all ratings
- **Transparency**: All ratings and scores are publicly viewable on the blockchain
- **Dispute Management**: Manufacturers can flag ratings for review
- **Access Control**: Only registered manufacturers can be rated, preventing spam

## Smart Contract Functions

### Public Functions

#### Manufacturer Management
- `register-manufacturer` - Register a new manufacturer with name and details
- `get-manufacturer` - Retrieve manufacturer profile and reputation score
- `get-manufacturer-rating-count` - Get total number of ratings for a manufacturer

#### Rating Functions
- `submit-rating` - Submit a rating (1-5) with optional comment for a manufacturer
- `get-rating` - Retrieve a specific rating by ID
- `get-user-rating-for-manufacturer` - Check if a user has already rated a manufacturer
- `flag-rating` - Flag a rating as disputed (manufacturer only)

### Read-Only Functions
- `get-total-manufacturers` - Get total number of registered manufacturers
- `get-total-ratings` - Get total number of ratings submitted
- `calculate-reputation-score` - Calculate current reputation score for any manufacturer

## Data Structures

### Manufacturer Profile
```clarity
{
  name: string,
  registration-block: uint,
  total-ratings: uint,
  sum-of-ratings: uint,
  reputation-score: uint,
  is-active: bool
}
```

### Rating
```clarity
{
  manufacturer: principal,
  rater: principal,
  score: uint (1-5),
  comment: string,
  timestamp: uint,
  is-disputed: bool
}
```

## Usage Example

1. **Register as a Manufacturer**
   ```clarity
   (contract-call? .supply-chain-reputation register-manufacturer 
     "Acme Manufacturing" 
     "High-quality electronics manufacturer")
   ```

2. **Submit a Rating**
   ```clarity
   (contract-call? .supply-chain-reputation submit-rating 
     'SP2MANUFACTURER... 
     u5 
     "Excellent quality and on-time delivery")
   ```

3. **Check Reputation**
   ```clarity
   (contract-call? .supply-chain-reputation get-manufacturer 'SP2MANUFACTURER...)
   ```

## Installation & Testing

1. **Check contracts**
   ```bash
   clarinet check
   ```

2. **Run tests**
   ```bash
   npm test
   ```

3. **Deploy**
   ```bash
   clarinet integrate
   ```

## Security Considerations

- One rating per user per manufacturer prevents spam
- Immutable ratings ensure transparency
- Dispute flagging allows for review process
- Principal-based authentication ensures accountability

## Future Enhancements

- Weighted ratings based on rater reputation
- Time-decay for older ratings
- Category-specific ratings (quality, delivery, communication)
- Verified purchase requirements
- Multi-sig dispute resolution

## License

MIT License
