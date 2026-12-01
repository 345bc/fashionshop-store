"use client";

import { useEffect, useState, type KeyboardEvent } from "react";
import { getProvinces, getWards, type AddressOption } from "@/service/addressService";

function SearchableSelect({
  id,
  value,
  onChange,
  options,
  placeholder,
  disabled = false,
  loading = false,
  hasError = false
}: {
  id: string;
  value: string | number;
  onChange: (val: string | number) => void;
  options: { value: string | number; label: string }[];
  placeholder: string;
  disabled?: boolean;
  loading?: boolean;
  hasError?: boolean;
}) {
  const [isOpen, setIsOpen] = useState(false);
  const [search, setSearch] = useState("");
  const [activeIndex, setActiveIndex] = useState(-1);
  const listId = `${id}-options`;
  const errorId = `${id}-error`;
  const filteredOptions = options.filter(option => option.label.toLowerCase().includes(search.toLowerCase()));
  const selectedLabel = options.find(option => option.value === value)?.label ?? "";
  const expanded = isOpen && !disabled && !loading;
  const activeId = expanded && filteredOptions[activeIndex] ? `${listId}-${activeIndex}` : undefined;

  useEffect(() => {
    if (activeId) document.getElementById(activeId)?.scrollIntoView({ block: "nearest" });
  }, [activeId]);

  function close() {
    setIsOpen(false);
    setSearch("");
    setActiveIndex(-1);
  }

  function choose(option: (typeof options)[number]) {
    onChange(option.value);
    close();
  }

  function handleKeyboard(event: KeyboardEvent<HTMLInputElement>) {
    if (event.nativeEvent.isComposing) return;
    if (event.key === "ArrowDown" || event.key === "ArrowUp") {
      event.preventDefault();
      setIsOpen(true);
      const direction = event.key === "ArrowDown" ? 1 : -1;
      setActiveIndex(index => {
        if (!filteredOptions.length) return -1;
        if (index < 0) return direction > 0 ? 0 : filteredOptions.length - 1;
        return Math.max(0, Math.min(index + direction, filteredOptions.length - 1));
      });
    } else if (expanded && event.key === "Enter") {
      event.preventDefault();
      if (filteredOptions[activeIndex]) choose(filteredOptions[activeIndex]);
    } else if (expanded && event.key === "Escape") {
      event.preventDefault();
      event.stopPropagation();
      close();
    }
  }

  return (
    <div className="relative w-full">
      <div className="relative">
        <input
          id={id}
          type="text"
          role="combobox"
          aria-autocomplete="list"
          aria-expanded={expanded}
          aria-controls={expanded ? listId : undefined}
          aria-activedescendant={activeId}
          aria-invalid={hasError || undefined}
          aria-describedby={hasError ? errorId : undefined}
          disabled={disabled || loading}
          value={expanded ? search : selectedLabel}
          onChange={(event) => {
            setSearch(event.target.value);
            setActiveIndex(-1);
            setIsOpen(true);
          }}
          onClick={() => setIsOpen(true)}
          onKeyDown={handleKeyboard}
          onBlur={close}
          placeholder={loading ? "Đang tải..." : placeholder}
          className={`w-full border ${hasError ? "border-red-500 focus:border-red-500 focus:ring-red-500" : "border-gray-300 focus:border-black focus:ring-black"} rounded-lg pl-4 pr-10 py-3.5 text-[15px] font-medium text-gray-900 placeholder-gray-500 focus:ring-2 outline-none transition-colors text-ellipsis ${disabled || loading ? "bg-gray-100 text-gray-600 cursor-not-allowed disabled:opacity-100" : "bg-white cursor-text"}`}
        />
        <span aria-hidden="true" className="absolute right-3.5 top-1/2 -translate-y-1/2 material-symbols-outlined text-gray-500 pointer-events-none text-[20px]">
          expand_more
        </span>
      </div>

      {expanded && (
        <div className="absolute z-10 w-full mt-2 bg-white border border-gray-200 rounded-lg shadow-[0_4px_20px_-4px_rgba(0,0,0,0.1)] max-h-60 overflow-auto py-2">
          <ul id={listId} role="listbox" aria-labelledby={`${id}-label`}>
            {filteredOptions.map((option, index) => (
              <li
                key={option.value}
                id={`${listId}-${index}`}
                role="option"
                aria-selected={value === option.value}
                onMouseDown={event => event.preventDefault()}
                onClick={() => choose(option)}
                className={`px-4 py-2.5 text-[15px] cursor-pointer hover:bg-gray-100 ${activeIndex === index ? "bg-gray-100 outline outline-1 outline-inset outline-gray-500" : ""} ${value === option.value ? "font-bold text-black" : "text-gray-700 font-medium"}`}
              >
                {option.label}
              </li>
            ))}
          </ul>
          {!filteredOptions.length && <p role="status" className="px-4 py-3 text-sm text-gray-600 text-center">Không tìm thấy kết quả</p>}
        </div>
      )}
    </div>
  );
}

type Props = {
  city: string;
  ward: string;
  onChange: (city: string, ward: string) => void;
  showError?: boolean;
};
type Result = { options?: AddressOption[]; error?: string; attempt: number; provinceCode?: number };
export default function CheckoutAddressFields({ city, ward, onChange, showError }: Props) {
  const [provinceAttempt, setProvinceAttempt] = useState(0);
  const [wardAttempt, setWardAttempt] = useState(0);
  const [provinceResult, setProvinceResult] = useState<Result | null>(null);
  const [wardResult, setWardResult] = useState<Result | null>(null);
  const provinces = provinceResult?.attempt === provinceAttempt ? provinceResult : null;
  const provinceCode = provinces?.options?.find(option => option.name === city)?.code;
  const wards = wardResult?.provinceCode === provinceCode && wardResult?.attempt === wardAttempt ? wardResult : null;

  useEffect(() => {
    const controller = new AbortController();
    getProvinces(controller.signal).then(options => {
      if (!controller.signal.aborted) setProvinceResult({ options, attempt: provinceAttempt });
    }).catch(cause => {
      if (!controller.signal.aborted) setProvinceResult({ error: cause instanceof Error ? cause.message : "Không tải được tỉnh/thành phố", attempt: provinceAttempt });
    });
    return () => controller.abort();
  }, [provinceAttempt]);

  useEffect(() => {
    if (!provinceCode) return;
    const controller = new AbortController();
    getWards(provinceCode, controller.signal).then(options => {
      if (!controller.signal.aborted) setWardResult({ options, provinceCode, attempt: wardAttempt });
    }).catch(cause => {
      if (!controller.signal.aborted) setWardResult({ error: cause instanceof Error ? cause.message : "Không tải được phường/xã", provinceCode, attempt: wardAttempt });
    });
    return () => controller.abort();
  }, [provinceCode, wardAttempt]);

  return <>
    <div id="checkout-address-fields" className="md:col-span-1">
      <label id="checkout-city-label" htmlFor="checkout-city" className="mb-2 block text-sm font-medium">Tỉnh / Thành phố</label>
      <SearchableSelect
        id="checkout-city"
        value={provinceCode ?? ""}
        onChange={val => {
          const province = provinces?.options?.find(option => option.code === Number(val));
          onChange(province?.name ?? "", "");
        }}
        options={(provinces?.options || []).map(opt => ({ value: opt.code, label: opt.name }))}
        placeholder={!provinces ? "Đang tải tỉnh/thành phố..." : "Chọn Tỉnh/Thành phố"}
        disabled={!provinces?.options}
        loading={!provinces}
        hasError={showError && !city}
      />
      {provinces?.error && <p className="text-sm text-gray-600 mt-2" role="alert">{provinces.error} <button type="button" className="underline font-semibold" onClick={() => setProvinceAttempt(value => value + 1)}>Thử lại</button></p>}
      {showError && !city && <p className="text-[13px] text-red-600 mt-1.5" id="checkout-city-error" role="alert">Vui lòng chọn tỉnh/thành phố</p>}
    </div>
    <div className="md:col-span-1">
      <label id="checkout-ward-label" htmlFor="checkout-ward" className="mb-2 block text-sm font-medium">Phường / Xã</label>
      <SearchableSelect
        id="checkout-ward"
        value={ward}
        onChange={val => onChange(city, String(val))}
        options={(wards?.options || []).map(opt => ({ value: opt.name, label: opt.name }))}
        placeholder={!provinceCode ? "Chọn tỉnh/thành phố trước" : !wards ? "Đang tải phường/xã..." : "Chọn Phường/Xã"}
        disabled={!provinceCode || !wards?.options}
        loading={!!provinceCode && !wards}
        hasError={showError && !ward && !!city}
      />
      {wards?.error && <p className="text-sm text-gray-600 mt-2" role="alert">{wards.error} <button type="button" className="underline font-semibold" onClick={() => setWardAttempt(value => value + 1)}>Thử lại</button></p>}
      {showError && !ward && !!city && <p className="text-[13px] text-red-600 mt-1.5" id="checkout-ward-error" role="alert">Vui lòng chọn phường/xã</p>}
    </div>
  </>;
}
