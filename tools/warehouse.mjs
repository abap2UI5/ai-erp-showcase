// The pinned transpiler exposes typed attributes for both public and private
// state. Only copy values from the four warehouse objects. Constructors and
// the source factory own the references between them.
function fields(obj) {
  return Object.entries(obj.constructor.ATTRIBUTES)
    .filter(([, attr]) => attr.is_class !== "X")
    .map(([name]) => name.toLowerCase())
    .map(name => [name, obj[name] ?? obj.FRIENDS_ACCESS_INSTANCE[name]])
    .filter(([, value]) => !(value instanceof abap.types.ABAPObject));
}

function objects(model) {
  const { source, calc, advice } = model.get();
  const master = source.get();
  return [master.FRIENDS_ACCESS_INSTANCE.mo_source.get(), master, calc.get(), advice.get()];
}

export function pack(value) {
  if (value.array) return value.array().map(pack);
  if (value instanceof abap.types.Structure) return Object.values(value.get()).map(pack);
  return value.get();
}

export function snapshot(model) {
  return objects(model).map(obj => Object.fromEntries(fields(obj).map(([name, value]) => [name, pack(value)])));
}

// Dates in the mock are relative to the day the sample was constructed.
// Work in UTC calendar days so a DST boundary cannot change the age of stock.
function utc(day) {
  return Date.UTC(+day.slice(0, 4), +day.slice(4, 6) - 1, +day.slice(6));
}

export function unpack(target, data, offset) {
  if (target.array) {
    target.clear();
    for (const row of data) {
      if (target.appendInitial) unpack(target.appendInitial(), row, offset);
      else {
        const item = target.getRowType().clone();
        unpack(item, row, offset);
        if (target.insert(item).subrc) throw Error("Duplicate warehouse key");
      }
    }
  } else if (target instanceof abap.types.Structure) {
    const parts = Object.values(target.get());
    if (parts.length !== data.length) throw Error("Warehouse structure mismatch");
    for (let i = 0; i < parts.length; i++) unpack(parts[i], data[i], offset);
  } else if (offset && target instanceof abap.types.Date && data !== "00000000") {
    target.set(new Date(utc(data) + offset).toISOString().slice(0, 10).replaceAll("-", ""));
  } else target.set(data);
}

export async function restore(data, today = data[0].mv_key_date) {
  const offset = utc(today) - utc(data[0].mv_key_date);
  const C = abap.Classes;
  const factory = C.ZCERP_CL_EWM_WHM_SOURCES;
  const model = factory.initial_model.clone();
  const { source, calc, advice } = model.get();
  source.set(await factory.get());
  calc.set(await new C.ZCERP_CL_EWM_WHM_CALC().constructor_({source}));
  advice.set(await new C.ZCERP_CL_EWM_WHM_ADVICE().constructor_({source, calc}));
  objects(model).forEach((obj, index) => {
    for (const [name, value] of fields(obj)) unpack(value, data[index][name], offset);
  });
  return model;
}

// Seed the existing daily cache on first use only. ABAP still checks the
// pristine flag, threshold and date on every request, including after edits.
export function installWarehouse(json) {
  const C = abap.Classes;
  const factory = C.ZCERP_CL_EWM_WHM_SOURCES;
  const load = factory.load;
  factory.load = async function (input) {
    if (C.ZABAPUTIL_CL_BUS_MOCK.warehouse_pristine.get() === "X"
        && (input?.old_days?.get() ?? 90) === 90) {
      factory.load = load;
      try {
        const now = await C.ZABAPUTIL_CL_UTIL_UTIL_CONTEXT.time_get_user_now();
        const today = now.get().date.get();
        const model = await restore(JSON.parse(json), today);
        factory.initial_model.set(model);
        factory.initial_date.set(today);
      } catch (error) {
        console.warn("Recalculating the demo warehouse", error);
      }
    }
    return load.call(this, input);
  };
}
