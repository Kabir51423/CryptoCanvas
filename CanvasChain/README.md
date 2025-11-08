# PixelForge - Digital Art Collection Management

A decentralized art portfolio and collection system built on the Stacks blockchain, enabling artists and curators to create galleries, manage artwork collections, and collaborate with other creators.

## Overview

PixelForge is a smart contract that provides artists and curators with a decentralized platform for managing digital art collections. The system implements a flexible permission model allowing gallery owners to collaborate with other creators while maintaining control over their collections.

## Features

- **Gallery Management**: Create and manage digital art galleries
- **Artwork Storage**: Store artwork hashes with descriptive metadata
- **Collaborative Curation**: Three-tier permission system for team collaboration
- **Gallery Archiving**: Archive galleries to preserve collections without deletion
- **Curatorship Transfer**: Transfer gallery ownership to other artists
- **View Tracking**: Monitor gallery and artwork access statistics
- **Platform Controls**: System-level freeze functionality for maintenance

## Architecture

### Data Structures

**Galleries**
- gallery-id: Unique identifier
- curator: Principal address of gallery curator
- title: Gallery name or theme
- created-at: Block height of creation
- is-archived: Archive status
- view-count: Number of times gallery has been accessed

**Artworks**
- gallery-id: Associated gallery identifier
- artwork-id: Unique artwork identifier within gallery
- artwork-hash: 32-byte hash of the artwork file
- description: Artwork description and metadata
- created-at: Block height of creation
- last-viewed: Block height of last access
- privacy-level: Required permission tier to view

**Curator Rights**
- gallery-id: Associated gallery identifier
- collaborator: Principal address of authorized collaborator
- permission-tier: Level of access granted
- granted-at: Block height when access was granted
- granted-by: Principal who granted the access

## Permission Tiers

1. **TIER_VIEWER (1)**: Read-only access to view artworks
2. **TIER_CONTRIBUTOR (2)**: Ability to add artworks and update descriptions
3. **TIER_CURATOR (3)**: Full control including artwork removal and gallery archiving

## Public Functions

### Gallery Operations

**create-gallery**
```clarity
(define-public (create-gallery (title (string-ascii 64))))
```
Creates a new gallery with the specified title. Returns the gallery ID.

**set-gallery-archive**
```clarity
(define-public (set-gallery-archive (gallery-id uint) (archived bool)))
```
Archives or unarchives a gallery. Requires CURATOR permission. Archived galleries cannot be modified.

**transfer-curatorship**
```clarity
(define-public (transfer-curatorship (gallery-id uint) (new-curator principal)))
```
Transfers gallery curatorship to another user. Only callable by current curator.

### Artwork Management

**add-artwork**
```clarity
(define-public (add-artwork 
    (gallery-id uint) 
    (artwork-id (string-ascii 32)) 
    (artwork-hash (buff 32))
    (description (string-ascii 256))
    (privacy-level uint)))
```
Adds a new artwork to a gallery. Requires CONTRIBUTOR permission.

**view-artwork**
```clarity
(define-public (view-artwork (gallery-id uint) (artwork-id (string-ascii 32))))
```
Retrieves artwork information. Requires VIEWER permission.

**update-artwork-description**
```clarity
(define-public (update-artwork-description 
    (gallery-id uint) 
    (artwork-id (string-ascii 32))
    (new-description (string-ascii 256))))
```
Updates the description of an artwork. Requires CONTRIBUTOR permission.

**remove-artwork**
```clarity
(define-public (remove-artwork (gallery-id uint) (artwork-id (string-ascii 32))))
```
Permanently removes an artwork from a gallery. Requires CURATOR permission.

### Collaboration Management

**grant-curator-rights**
```clarity
(define-public (grant-curator-rights 
    (gallery-id uint) 
    (collaborator principal) 
    (permission-tier uint)))
```
Grants curator rights to a collaborator for a specific gallery. Only callable by gallery curator.

**revoke-curator-rights**
```clarity
(define-public (revoke-curator-rights (gallery-id uint) (collaborator principal)))
```
Revokes all curator rights from a collaborator. Only callable by gallery curator.

### Administrative Functions

**freeze-platform**
```clarity
(define-public (freeze-platform (frozen bool)))
```
Freezes or unfreezes the entire platform. Only callable by contract owner.

## Read-Only Functions

**get-gallery-info**
```clarity
(define-read-only (get-gallery-info (gallery-id uint)))
```
Returns complete information about a gallery.

**get-curator-rights**
```clarity
(define-read-only (get-curator-rights (gallery-id uint) (collaborator principal)))
```
Returns curator rights for a specific collaborator and gallery.

**get-user-galleries**
```clarity
(define-read-only (get-user-galleries (user principal)))
```
Returns list of gallery IDs associated with a user.

**artwork-exists**
```clarity
(define-read-only (artwork-exists (gallery-id uint) (artwork-id (string-ascii 32))))
```
Checks if a specific artwork exists in a gallery.

**get-next-gallery-id**
```clarity
(define-read-only (get-next-gallery-id))
```
Returns the next available gallery ID.

**is-platform-frozen**
```clarity
(define-read-only (is-platform-frozen))
```
Returns the current freeze status of the platform.

## Error Codes

- **ERR_UNAUTHORIZED (100)**: Caller lacks required authorization
- **ERR_ARTWORK_NOT_FOUND (101)**: Requested artwork does not exist
- **ERR_ARTWORK_ALREADY_EXISTS (102)**: Artwork ID already exists in gallery
- **ERR_INVALID_PARAMS (103)**: Invalid function parameters provided
- **ERR_GALLERY_NOT_FOUND (104)**: Requested gallery does not exist
- **ERR_INSUFFICIENT_PERMISSIONS (105)**: Caller lacks required permissions
- **ERR_GALLERY_ARCHIVED (106)**: Operation not allowed on archived gallery
- **ERR_INVALID_SIGNATURE (107)**: Signature verification failed

## Security Features

### Input Validation
All user inputs are validated before processing:
- Artwork IDs must be non-empty
- Artwork hashes must be non-empty
- Descriptions format is validated
- Permission tiers are bounded
- Principal addresses are checked for self-referential operations

### Access Control
- Gallery curators have full control over their galleries
- Permission checks occur before all sensitive operations
- Archived galleries prevent modifications while maintaining read access
- Platform freeze prevents all operations during emergencies

### Artwork Integrity
- Only artwork hashes are stored on-chain
- Immutable creation timestamps
- Access tracking for provenance verification
- Privacy levels control artwork visibility

### Audit Trail
- All artwork access is timestamped
- Gallery view counts are maintained
- Rights grants are tracked with granter information

## Usage Examples

### Creating a Gallery
```clarity
(contract-call? .pixelforge create-gallery "Contemporary Digital Art 2024")
;; Returns: (ok u1)
```

### Adding Artwork
```clarity
(contract-call? .pixelforge add-artwork 
    u1 
    "piece-001" 
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
    "Abstract composition exploring blockchain themes"
    u2)
;; Returns: (ok true)
```

### Granting Curator Rights
```clarity
(contract-call? .pixelforge grant-curator-rights 
    u1 
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    u2)
;; Returns: (ok true)
```

### Viewing Artwork
```clarity
(contract-call? .pixelforge view-artwork u1 "piece-001")
;; Returns: (ok {artwork-hash: ..., description: ..., ...})
```

### Archiving a Gallery
```clarity
(contract-call? .pixelforge set-gallery-archive u1 true)
;; Returns: (ok true)
```

## Deployment

1. Deploy the contract to the Stacks blockchain
2. The deploying address becomes the CONTRACT_OWNER
3. Contract starts with platform unfrozen
4. First gallery ID will be 1

## Best Practices

1. **Artwork Storage**: Store only cryptographic hashes of artwork files, never the actual files on-chain
2. **Off-Chain Storage**: Use decentralized storage solutions (IPFS, Arweave) for actual artwork files
3. **Hash Generation**: Use consistent hashing algorithms (SHA-256) for artwork verification
4. **Permissions**: Grant minimum necessary permissions to collaborators
5. **Gallery Archiving**: Archive galleries when collections are complete to preserve integrity
6. **Regular Audits**: Monitor view counts and access patterns
7. **Metadata**: Use description field for comprehensive artwork metadata
8. **Privacy Levels**: Set appropriate privacy levels based on artwork sensitivity

## Integration Guidelines

### Off-Chain Systems
Integrating systems should:
1. Store actual artwork files in decentralized storage
2. Generate and verify artwork hashes
3. Use smart contract for access control verification
4. Maintain separate databases for extended metadata
5. Implement user-friendly gallery browsing interfaces

### Artwork Hash Generation
Recommended approach for artwork hashing:
```
hash = SHA256(artwork_file_bytes + metadata + timestamp)
```

### Metadata Standards
Consider using standardized metadata formats:
- Dublin Core for general metadata
- EXIF for digital artwork properties
- Custom JSON schemas for extended information

## Use Cases

### Individual Artists
- Create personal portfolio galleries
- Organize artwork by theme or series
- Control access to work-in-progress pieces
- Track artwork provenance and view statistics

### Collaborative Projects
- Grant contributor access to team members
- Co-curate exhibition galleries
- Manage group art collections
- Coordinate multi-artist showcases

### Art Institutions
- Manage digital exhibition spaces
- Curate permanent collections
- Grant tiered access to staff and researchers
- Archive historical collections

### NFT Integration
- Link NFT metadata to gallery artworks
- Provide verifiable artwork provenance
- Create curated NFT collections
- Enable gallery-based NFT discovery

## Limitations

- Maximum 100 galleries per user tracked in user-galleries map
- Artwork IDs limited to 32 characters
- Descriptions limited to 256 characters
- Gallery titles limited to 64 characters
- Artwork hashes must be exactly 32 bytes
- No built-in royalty or sales mechanisms

## Development

### Testing
Ensure comprehensive testing of:
- Permission tier boundaries
- Gallery archive enforcement
- Curatorship transfers
- Platform freeze functionality
- Input validation
- Access control logic
- View counting accuracy

### Security Considerations
- Contract owner has significant control via platform freeze
- Gallery curators have complete control over their galleries
- No mechanism to recover lost curator access
- Artwork hashes are visible on-chain to all users
- Archived galleries cannot be unarchived without proper authorization

## Future Enhancements

Potential improvements for future versions:
- Batch artwork operations for efficiency
- Gallery categories and tagging system
- Search and discovery mechanisms
- Integration with NFT standards
- Royalty tracking and distribution
- Collaborative editing of artwork metadata
- Gallery reputation and rating system
- Cross-gallery artwork references

## Maintenance and Upgrades

The contract includes a platform freeze feature that allows the contract owner to temporarily disable all operations for system updates or emergency situations. During freeze:
- All public functions are disabled
- Read-only functions remain accessible
- No modifications can be made to galleries or artworks

## Community and Ecosystem

PixelForge is designed to integrate with the broader digital art ecosystem:
- Compatible with standard blockchain art platforms
- Supports decentralized storage integration
- Enables community-driven curation
- Facilitates artist collaboration and networking

## Support and Contribution

For issues, questions, or contributions regarding art collection management, collaboration features, or technical implementation, please refer to the project repository or contact the development team.


## Version

Current Version: 1.0.0

## Disclaimer

This smart contract provides technical infrastructure for digital art collection management but does not guarantee artwork authenticity, value, or copyright compliance. Users are responsible for ensuring they have appropriate rights to artwork they add to galleries and must comply with all applicable copyright and intellectual property laws.