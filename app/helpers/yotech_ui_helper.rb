# frozen_string_literal: true

module YotechUiHelper
  module_function

  def yotech_btn_primary(extra = nil)
    [
      'inline-flex items-center justify-center gap-2 px-6 py-3 rounded-2xl font-semibold',
      'text-white bg-[#291434] hover:bg-[#3d1f4d] transition-colors shadow-sm disabled:opacity-50',
      extra
    ].compact.join(' ')
  end

  def yotech_btn_secondary(extra = nil)
    [
      'inline-flex items-center justify-center gap-2 px-6 py-3 rounded-2xl font-semibold',
      'border border-base-300 hover:bg-base-200 transition-colors',
      extra
    ].compact.join(' ')
  end

  def yotech_input
    'w-full px-4 py-3 rounded-xl border border-base-300 bg-base-100 ' \
      'focus:outline-none focus:ring-2 focus:ring-[#291434]/20 focus:border-[#291434]'
  end
end