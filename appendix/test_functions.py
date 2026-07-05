# Used in the experiment:
def string_from_vector_bool(data):
    return ",".join(str(int(i)) for i in data)


def _parse_date(date):
    if date is None:
        date = Timestamp()
    if isinstance(date, Timestamp):
        date = date.toLocal()
    d = dateutil.parser.parse(date)
    if d.tzinfo is None:
        d = d.replace(tzinfo=dateutil.tz.tzlocal())
    return d.astimezone(dateutil.tz.tzutc()).replace(tzinfo=None).isoformat()


# Considered, but not used in the experiment:
def elapsed_tid(cls, reference, new):
    time_difference = new.toTimestamp() - reference.toTimestamp()
    return np.int64(time_difference * 1.0e6 // cls._period)


def get_array_data(data, path=None, squeeze=True):
    text = "Expected a Hash, but got type %s instead!" % type(data)
    assert isinstance(data, Hash), text
    array = _build_ndarray(data, path=path, squeeze=squeeze)
    return array


async def getSchema(device, onlyCurrentState=False):
    if isinstance(device, ProxyBase):
        if not onlyCurrentState:
            return Schema(name=device.classId, hash=device._schema_hash)
        else:
            device = device._deviceId

    schema, _ = await get_instance().call(device, "slotGetSchema", onlyCurrentState)
    return schema


def hashToDict(h):
    d = dict()
    for k, v in h.items():
        if isinstance(v, Hash):
            d[k] = hashToDict(v)
        elif isinstance(v, (list, tuple)):
            if len(v) > 0 and isinstance(v[0], Hash):
                d[k] = [hashToDict(vv) for vv in v]
            else:
                d[k] = v
        else:
            d[k] = v
    return d
