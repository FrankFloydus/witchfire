extends RefCounted
## Shared fingerless cuts in the left drawing's half-resolution space.
## The hand owns the outer contour, the openings and all finger motion.
## Each path crosses the proximal phalanges and ducks behind folded tips.
## The two points map the Rest fabric panel from wrist to knuckles.
## Zero hides the dorsal panel on palms and edge views.
const CUTS := {
	"rest": ["M111 282 L236 240 Q258 236 272 255 L299 216 Q340 214 352 251 L357 236 Q393 243 392 278 L360 299 Q340 316 349 342 L353 349 Q391 356 392 395 L356 453", Vector4(190,445,302,281)],
	"clasp": ["M115 263 L229 246 Q260 238 273 252 L296 211 Q334 213 341 247 L336 259 L361 239 Q392 245 397 280 L356 314 L369 373 Q395 382 407 424 L351 469", Vector4(191,445,308,285)],
	"channel": ["M118 228 L231 217 Q265 220 272 242 L287 198 Q318 198 340 209 Q370 229 351 257 Q344 260 352 267 Q350 279 339 297 L326 297 Q342 313 330 332 L337 338 L354 338 Q381 346 385 380 L341 452", Vector4(191,445,282,268)],
	"push": ["M110 245 Q153 233 182 212 L193 226 L200 204 Q232 194 255 214 L249 232 L262 193 Q299 187 316 215 L305 242 L329 222 Q356 220 370 258 L345 309 L345 350 L373 351 Q401 370 395 408 L356 458", Vector4(190,445,254,272)],
	"grasp_reach": ["M108 253 Q141 246 178 224 L188 239 L190 201 Q215 189 246 206 L246 224 L261 189 Q292 188 309 210 L301 233 L323 218 Q354 221 363 252 L346 310 L349 352 L369 342 Q397 358 388 394 L341 454", Vector4(190,445,251,270)],
	"grasp_curl": ["M127 237 L214 221 Q238 195 280 196 Q308 197 316 220 L303 249 L345 238 Q370 237 378 260 L345 319 L345 345 L361 352 Q392 353 398 388 L335 462", Vector4(190,445,281,265)],
	"grasp_squeeze": ["M115 236 L222 216 L254 230 L300 192 Q328 193 343 225 L324 259 L352 241 Q378 247 379 277 L345 315 L330 364 L370 335 Q400 344 400 383 L341 451", Vector4(193,445,289,279)],
	"grasp_crush": ["M125 196 L376 185 L381 288 Q362 292 342 331 Q331 349 343 371 Q370 373 386 389 L408 442 L357 459", Vector4(190,445,297,282)],
	"turn_edge": ["M126 225 L311 205 Q349 207 368 234 L345 252 Q324 249 309 270 Q283 288 280 312 Q293 333 324 340 Q353 342 348 375 L337 400 L330 469", Vector4.ZERO],
	"turn_palm": ["M113 260 Q171 239 223 269 L256 281 L293 262 Q323 278 324 310 Q348 312 360 334 Q378 343 388 363 Q399 375 403 400 L346 460", Vector4.ZERO],
	"palm_closing": ["M108 229 Q205 227 250 262 L268 286 Q250 316 268 339 Q259 362 289 370 Q281 392 309 396 Q305 418 355 420 L369 457", Vector4.ZERO],
	"palm_closed": ["M113 276 Q173 278 210 323 Q217 337 206 345 Q194 364 211 385 Q204 407 235 419 Q226 450 290 451 L345 463", Vector4.ZERO],
	"snap_press": ["M111 211 L276 222 L290 195 Q323 196 344 221 L300 267 Q291 295 310 332 L354 312 Q373 313 378 348 L313 391 L314 441", Vector4(189,446,273,277)],
	"snap_strike": ["M112 233 L271 224 L307 198 Q340 199 354 232 L311 271 Q301 299 314 333 L356 302 Q371 307 382 337 L316 391 L309 448", Vector4(189,446,275,279)],
	"ward_seal": ["M119 210 L168 244 Q189 245 200 255 L211 218 Q231 211 242 224 L244 186 Q265 177 287 196 L286 220 L298 186 Q327 185 346 204 L331 273 L336 346 L348 322 Q383 328 386 358 L346 447", Vector4(188,445,242,266)],
}
const WRIST := " L298 491 Q259 508 228 498 Q205 443 133 428 L104 420 Z"
static var masks := {}

static func mask_for(pose: String) -> Texture2D:
	if not masks.has(pose):
		var path: String = CUTS[pose][0] + WRIST
		# Alpha cuts the cloth. Red is fabric, green binding, blue stitches.
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="424" height="424" viewBox="90 104 424 424">'
		svg += '<g stroke-linejoin="round"><path d="%s" fill="red" stroke="black" stroke-width="9"/>' % path
		svg += '<path d="%s" fill="none" stroke="#00ff00" stroke-width="6"/>' % path
		svg += '<path d="%s" fill="none" stroke="blue" stroke-width="1.7" stroke-dasharray="3 3"/></g></svg>' % path
		var mask := Image.new()
		if mask.load_svg_from_string(svg) != OK:
			push_error("Cannot rasterize glove cut for " + pose)
			return null
		masks[pose] = ImageTexture.create_from_image(mask)
	return masks[pose]
