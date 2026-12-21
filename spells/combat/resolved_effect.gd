@abstract
class_name ResolvedEffect
extends RefCounted
## Mutable numbers belong to a single emission or contact. A target must never
## alter the snapshot used by the next body in a wave or tick of a stream.
@abstract func for_contact() -> ResolvedEffect
