extends Node
## Слой монетизации.
## В ПК-прототипе реклама работает как честная демо-вставка (без сети),
## а награда начисляется во внутриигровой баланс стрима.
## Для сборки под RuStore сюда подключаются RuStore Ads / RuStore Billing Pay (см. README).

const REWARD_AD_BONUS := 150
const REWARD_AD_COOLDOWN := 75.0
const REWARD_AD_DURATION := 3.5
const REWARD_AD_MAX_PER_STREAM := 3

var ad_cooldown_left := 0.0
var ads_watched := 0
var is_demo := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if ad_cooldown_left > 0.0:
		ad_cooldown_left = maxf(0.0, ad_cooldown_left - delta)


func can_watch_ad() -> bool:
	return ad_cooldown_left <= 0.0


func begin_rewarded_ad() -> void:
	# Точка интеграции: RuStoreAds.showRewardedAd(). В демо просто запускаем оверлей.
	pass


func finish_rewarded_ad() -> void:
	ad_cooldown_left = REWARD_AD_COOLDOWN
	ads_watched += 1


func request_author_donation(_amount_rub: int) -> bool:
	# Точка интеграции: RuStore Billing Pay -> покупка цифрового товара "Поддержать автора".
	# В ПК-прототипе реальные платежи отключены.
	return false
