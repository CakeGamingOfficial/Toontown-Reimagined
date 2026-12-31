extends RefCounted

## WhisperFriendComingOnline and WhisperFriendLoggedOut. Watches which friends are in the game
## and says so when one arrives or leaves. The friends who are here when this Toon arrives
## are not news.

## A friend who changes places can be missing for a moment, so leaving takes this long to count.
const _GONE_AFTER := 6.0
const _EVERY := 0.5
## Seconds to learn who is already here.
const _SETTLE := 6.0

var _wait := 0.0
var _toon := 0
var _settle := _SETTLE
## Avatar number to how many seconds they have been missing. Only friends who are here.
var _here: Dictionary[int, float] = {}


## What there is to tell since the last look, as {text, av}.
func look(delta: float) -> Array[Dictionary]:
	var news: Array[Dictionary] = []
	_wait += delta
	if _wait < _EVERY:
		return news
	var step := _wait
	_wait = 0.0
	var me := ToonRoster.avatar_id()
	# On the Toon picker, or without a server, nobody is watching.
	if not ToonNet.networked() or me <= 0 or not ToonSocial.online(me):
		_toon = 0
		return news
	if me != _toon:
		_toon = me
		_settle = _SETTLE
		_here.clear()
	_settle -= step
	var friends: Dictionary[int, Dictionary] = {}
	for friend: Dictionary in FriendsBook.page(2):
		var av := FriendsBook.avatar_of(friend)
		if av > 0 and av != me:
			friends[av] = friend
	for av: int in friends:
		if not ToonSocial.online(av):
			continue
		if not _here.has(av) and _settle <= 0.0:
			news.append({"text": "%s is coming online!" % FriendsBook.shown_name(friends[av]), "av": av})
		_here[av] = 0.0
	for av: int in _here.keys():
		if not friends.has(av):
			_here.erase(av)
		elif not ToonSocial.online(av):
			_here[av] += step
			if _here[av] >= _GONE_AFTER:
				_here.erase(av)
				news.append({"text": "%s has logged out." % FriendsBook.shown_name(friends[av]), "av": av})
	return news
