require_relative "../test_helper"
require "minitest/mock"

class TestExchanger < MiniTest::Test
  def test_exchanger
    e = EmailAddress::Exchanger.new("gmail.com")
    assert_equal true, e.mxers.size > 1
    assert_equal :google, e.provider
    assert_equal "google.com", e.domains.first
    assert_equal "google.com", e.matches?("google.com")
    assert_equal false, e.matches?("fa00:1450:4013:c01::1a/16")
    assert_equal false, e.matches?("127.0.0.1/24")
    assert_equal true, e.mx_ips.size > 1
  end

  def test_not_found
    e = EmailAddress::Exchanger.new("oops.gmail.com")
    assert_equal 0, e.mxers.size
  end

  # getaddrinfo can open a UDP socket to each address, so only DNS queries are allowed
  def test_addresses_without_getaddrinfo
    IPSocket.stub(:getaddress, ->(*) { flunk "used IPSocket.getaddress" }) do
      ips = EmailAddress::Exchanger.new("gmail.com").mx_ips
      assert ips.size > 1
      assert ips.all? { |ip| IPAddr.new(ip) }
    end
  end

  def test_unresolvable_exchanger
    mx = Resolv::DNS::Resource::IN::MX.new(10, Resolv::DNS::Name.create("mx.example.com."))
    [Resolv::ResolvError, Resolv::ResolvTimeout].each do |error|
      dns = Object.new
      dns.define_singleton_method(:timeouts=) { |_| }
      dns.define_singleton_method(:getresources) { |*| [mx] }
      dns.define_singleton_method(:getaddress) { |_| raise error }
      Resolv::DNS.stub(:open, ->(&block) { block.call(dns) }) do
        assert_equal ["0.0.0.0"], EmailAddress::Exchanger.new("example.com").mx_ips
      end
    end
  end

  # assert_equal true, a.has_dns_a_record? # example.com has no MX'ers
  # def test_dns
  #  good = EmailAddress::Exchanger.new("gmail.com")
  #  bad  = EmailAddress::Exchanger.new("exampldkeie4iufe.com")
  #  assert_equal true, good.has_dns_a_record?
  #  assert_equal false, bad.has_dns_a_record?
  #  assert_equal "gmail.com", good.dns_a_record.first
  #  assert(/google.com\z/, good.mxers.first.first)
  #  #assert_equal 'google.com', good.domains.first
  # end
end
