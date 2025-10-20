# Safe Deployment Chain ID Adder

A bash script to add custom chain IDs to Safe deployment assets for a specific version.

## Usage

```bash
VERSION=<version> CHAIN_ID=<chain_id> [DEPLOYMENT_TYPE=<type>] ./scripts/add-chain-id.sh
```

### Environment Variables

- **VERSION** (required): The Safe version (e.g., "1.4.1", "1.3.0", "1.5.0")
- **CHAIN_ID** (required): The chain ID to add (e.g., "12345")
- **DEPLOYMENT_TYPE** (optional): The deployment type to use (default: "canonical")
  - Options: "canonical", "eip155", "zksync", or any custom deployment name

### Examples

```bash
# Add chain ID 12345 with canonical deployment type to version 1.4.1
VERSION=1.4.1 CHAIN_ID=12345 ./scripts/add-chain-id.sh

# Add chain ID 999999 with zksync deployment type to version 1.3.0
VERSION=1.3.0 CHAIN_ID=999999 DEPLOYMENT_TYPE=zksync ./scripts/add-chain-id.sh

# Add chain ID 888888 with eip155 deployment type to version 1.5.0
VERSION=1.5.0 CHAIN_ID=888888 DEPLOYMENT_TYPE=eip155 ./scripts/add-chain-id.sh
```

## What it does

1. **Validates** environment variables and version directory existence
2. **Finds** all asset JSON files for the specified version
3. **Adds** the chain ID to the `networkAddresses` section of each asset file
4. **Preserves** existing chain IDs (skips if already exists)
5. **Reports** success/failure statistics

## Output

The script provides detailed colored output showing:
- Configuration being used
- Processing status for each file
- Summary statistics
- Error messages if any issues occur

## Safety Features

- ✅ **Non-destructive**: Skips chain IDs that already exist
- ✅ **Validation**: Checks version format and chain ID format
- ✅ **Error handling**: Graceful error handling with detailed messages
- ✅ **Backup**: Always backup your files before running (git commit recommended)

## Requirements

- **bash** (available on most Unix-like systems)
- **jq** (JSON processor) - install with:
  - macOS: `brew install jq`
  - Ubuntu/Debian: `sudo apt-get install jq`
  - CentOS/RHEL: `sudo yum install jq`
- Write permissions to the asset files directory
- Valid Safe version directory structure

## File Structure

The script operates on files in the following structure:
```
src/assets/v<version>/
├── create_call.json
├── safe.json
├── safe_proxy_factory.json
└── ... (other asset files)
```

Each file contains a `networkAddresses` object that maps chain IDs to deployment types:
```json
{
  "networkAddresses": {
    "1": "canonical",
    "5": "canonical",
    "12345": "canonical"
  }
}
```

## Dependencies

This bash script has minimal dependencies compared to the Node.js version:
- Only requires `jq` for JSON processing
- No Node.js runtime needed
- Works on any Unix-like system with bash
