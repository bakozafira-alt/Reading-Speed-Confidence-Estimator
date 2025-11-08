# Reading Speed Confidence Estimator

A smart contract system built on the Stacks blockchain that estimates and tracks the gap between how fast users think they read versus how fast they actually read.

## Overview

The Reading Speed Confidence Estimator provides a decentralized way to measure, track, and analyze reading behaviors. This system helps users understand the reality of their reading comprehension through three key measurement contracts.

## Features

### Core Capabilities

- **Skimming vs Comprehension Tracking**: Measures the gap between scrolling speed and actual understanding
- **TL;DR Tolerance Analysis**: Models when readers abandon long-form content
- **Audiobook Speed Reality Check**: Detects the correlation between playback speed and retention rates

### Smart Contract Architecture

The system consists of three independent contracts:

1. **skimming-vs-comprehension-delta**: Captures and analyzes the difference between perceived reading speed and actual comprehension
2. **tl-dr-tolerance-curve**: Tracks user tolerance for long-form content and identifies drop-off patterns
3. **audiobook-2x-illusion-detector**: Monitors audiobook consumption patterns and retention metrics

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm
- Git

### Installation

```bash
git clone <repository-url>
cd Reading-Speed-Confidence-Estimator
npm install
```

### Running Tests

```bash
clarinet test
```

### Checking Contracts

```bash
clarinet check
```

## Contract Details

### Skimming vs Comprehension Delta

Tracks reading sessions and comprehension scores to identify patterns in reading behavior.

**Key Functions:**
- Record reading sessions with duration and content length
- Submit comprehension assessments
- Calculate delta between expected and actual understanding

### TL;DR Tolerance Curve

Models user behavior when encountering long-form content.

**Key Functions:**
- Track content length preferences
- Record abandonment points
- Generate tolerance profiles

### Audiobook 2x Illusion Detector

Analyzes the relationship between audiobook playback speed and information retention.

**Key Functions:**
- Log audiobook sessions with speed multipliers
- Record retention test results
- Calculate speed vs retention correlation

## Use Cases

- **Personal Development**: Track and improve reading effectiveness
- **Educational Platforms**: Assess student engagement and comprehension
- **Content Creators**: Optimize content length for audience retention
- **Research**: Gather data on reading behavior patterns

## Security Considerations

- All contracts are designed to be independent with no cross-contract calls
- User data is stored on-chain with privacy considerations
- No external dependencies or trait requirements

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

MIT License

## Contact

For questions or feedback, please open an issue on GitHub.
