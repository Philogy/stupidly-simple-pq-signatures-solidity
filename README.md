# Stupidly Simple Post Quantum Signing for Ethereum

This repo provides a minimal but robust, 12-line Solidity implementation of a
Lamport-style post-quantum signature scheme. This scheme is _post quantum_
because it does not rely on the hardness of prime factoring or elliptic curves.
In fact it doesn't even rely on lattices, **only hash functions**.

The cost of calling `SafeLamportSigner.approve` which verifies and stores a
signature is ~316k gas (EVM version `prague`).

## KISS (Keep it Simple Stupid)

Unlike other hash-only signature schemes such as SPHINCS+ and its variants (e.g.
SLH-DSA) the scheme is much simpler both conceptually and from an implementation
perspective. Structurally it's FORS (with k = 32, tree height a = 8).

The reduction in complexity is however not entirely free, to make the scheme robust it's
used as a one-time signature signature scheme, meaning every private
key may only securely be used to sign **one message**. Using it practically requires
rotating keys with every signature. The provided `SafeLamportSigner` has every signed
message include the next public key.

## Use with [Safe](https://safe.global/)

This repo also provides [`src/SafeLamportSigner.sol`](src/SafeLamportSigner.sol) a minimal, Safe-compatible signer. Along with [`pqsafe`](./pqsafe) a small CLI written using only bash, forge and basic UNIX utils such as `awk` to manage keys and submit transactions.

## Implementation

The implementation of signature verification itself is only 12 lines of
Solidity (18 lines, if you count the surrounding function declaration):

**[`src/Lamport.sol`](src/Lamport.sol)**

```solidity
function lamport8BitRecover(bytes32 digest, bytes32[DEPTH + 1][CHUNKS] calldata sig)
    internal
    pure
    returns (bytes32)
{
    bytes32[CHUNKS] memory roots;
    for (uint256 i = 0; i < CHUNKS; ++i) {
        uint256 value = uint8(digest[i]);
        bytes32 node = keccak256(abi.encode(sig[i][0]));
        for (uint256 j = 0; j < DEPTH; ++j) {
            bytes32 sibling = sig[i][j + 1];
            node = value % 2 == 0 ? keccak256(abi.encode(node, sibling)) : keccak256(abi.encode(sibling, node));
            value = value / 2;
        }
        roots[i] = node;
    }
    return keccak256(abi.encode(roots));
}
```

## How it Works

### Assumptions

The scheme only relies on the assumption that the hash function you're using (`keccak-256` for this implementation) is cryptographically secure, simplified it just means that you assume reversing it hard. So if I give you hash `h := keccak256(k)` it's very hard to find `k` or in fact in string `k'` such that `keccak256(k') = h` from just `h` alone.

### End Goal

The end goal is to have some logic our smart contract can execute to verify that
someone with the private key intended to sign exactly the given message.
Specifically the 32-byte digest (digest is just the hash of our message).

### Lamport Signatures

In Lamport's original signature scheme this is achieved quite simply by
generating 2 secrets per bit in our message. So `32 bytes x (8 bits / byte) x (2
secrets / bit)` = 512 secrets. So for each bit $i$ we'll have a pair of secrets
$(s_{i,0}, s_{i,1})$. Naively our public key is then just the hash of all our
secrets: $\{h(s_{0,0}),\ h(s_{0,1}),\ h(s_{1,0}),\ h(s_{1,1}), \dots\ ,
h(s_{255,0}), h(s_{255,1}) \}$.

Signing a message is then as simple is revealing the secret for the bit at every
position in the message we wish to sign. Say the bits start with `00110...` then
we'd reveal $\{ s_{0,0},\ s_{1, 0},\ s_{2, 1},\ s_{3, 1},\ s_{4, 0},\dots \}$

Verifying the signature is as simple as rehashing those secrets and verifying
the match. Our hash function tells us that this is only possible **if we knew
the secrets**.

This also reveals why the scheme is one-time, once you've revealed the secrets
for a bit at every position you can't sign a second message with the same
secrets without allowing someone to forge a signature for a different 3rd
message by combining secrets from the two signatures.

### Our Scheme

To make verification and storage a bit easier we make two simple extensions to
Lamport signatures:
1. The public key is the hash of concatenated hashes, this ensures we only have
   to keep track of one 32-byte value as our public key. This however also means
   the signature has to not only provide the secrets but also the opposing
   hashed secrets so that the public key can be reconstructed and compared
2. We generate 256 secrets per **byte** for every byte in our digest length (32),
   or rather 1 secret per possible byte value. We then commit to these values in
   a merkle tree. This allows us to sign a full byte using 9 hashes, giving us
   an efficiency of 1.13 hashes / bit in the signature rather than 2 hashes / bit.

This can be seen as a generalization of Lamport signatures where the base
Lamport signature scheme uses a merkle tree of depth 1 and we're using a merkle
tree of depth 8.

![](./assets/lamport-diagram.svg)
