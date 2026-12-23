module Main (main) where

import Control.Monad (unless)
import qualified Data.ByteString as BS
import Data.List (isInfixOf)
import qualified Data.Map.Strict as Map
import qualified Data.Text as T
import qualified Data.Text.Lazy as TL
import Localize
import Output
import Properties
import Registry
import Topology

must :: String -> Bool -> IO ()
must message pass = unless pass (fail message)

main :: IO ()
main = do
  let raw i k t pairs = Raw i k t t ("IOService:/" ++ show i) (Map.fromList pairs)
      dev i t vs = raw i Device t ([("idVendor",Number 1),("idProduct",Number 2)] ++ vs)
      child = dev 200 "Клавиатура\"\n\NUL" [("USBSpeed",Number 2)] []
      iface = raw 201 Interface "HID" [("bInterfaceClass",Number 3)] []
      net = raw 202 Network "en9" [("BSD Name",Str "en9"),("IOMaxTransferUnit",Number 1500)] []
      disk = raw 203 Media "Disk" [("BSD Name",Str "disk20"),("Size",Number 4096)] []
      hub = dev 100 "Hub" [("bDeviceClass",Number 9)] [child { descendants = [iface,net,disk] }]
      port i pairs = raw i Port "Port" (("port",Bytes (BS.pack [2,0,0,0])):pairs)
      hs = port 4 [("UsbProtocolCompanion (3.x)", Str "IOService:/5"),("UsbProtocol (2.0)",Flag True)] [hub]
      ss = port 5 [("UsbProtocol (3.x)", Flag True),("UsbIOPort",Str "IOService:/9")] []
      separate = port 6 [] []
      connector = raw 9 Connector "C" [("TransportsActive",Strings ["DisplayPort"])] []
      forest = buildTree [raw 1 Controller "Bus" [] [hs,ss,separate]] [connector]
      nodes = walk forest
      has n labelText val = any (\f -> (label f,value f) == (labelText,val)) (facts n)
      hasKey n keyText val = any (\f -> (factKey f,value f) == (keyText,val)) (facts n)
  must "merge explicit companions only" (map nodeID nodes == [1,4,100,200,6])
  must "decode little-endian port number" (any (\n -> nodeID n == 4 && title n == "Порт 2") nodes)
  must "propagate connector state" (any (\n -> nodeID n == 4 && has n "Активные транспорты" "DisplayPort" && hasKey n "transportsActive" "DisplayPort") nodes)
  must "preserve fractional negotiated speed" (any (\n -> has n "Скорость USB" "1.5 Mb/s" && hasKey n "usbSpeed" "1.5 Mb/s") nodes)
  must "attribute network / disk to nested device" (all (\n -> has n "BSD-имя" "disk20" == (nodeID n == 200)
    && hasKey n "bsdName" "disk20" == (nodeID n == 200)
    && has n "Интерфейс" "en9" == (nodeID n == 200)
    && hasKey n "networkInterface" "en9" == (nodeID n == 200)) nodes)
  must "classify hub" (any (\n -> kind n == Hub && nodeID n == 100) nodes)
  let json = TL.unpack (snapshotJSON forest)
  must "JSON includes schema 2 and field keys" ("\"schema\":2" `isInfixOf` json && "\"key\":\"bsdName\"" `isInfixOf` json)
  must "JSON escapes control characters, quotes and preserves Unicode" ("Клавиатура\\\"\\u000a\\u0000" `isInfixOf` json)
  must "terminal labels have no control characters" ('\NUL' `notElem` treeText id forest)
  let previous = deviceIndex forest
      replug = deviceIndex (buildTree [raw 1 Controller "Bus" [] [hub {descendants = [child {rid = 300}]}]] [])
  must "same device name re-enumerated with new registry ID" (map (\(s,n) -> (s,nodeID n)) (changes previous replug)
    == [("-",200),("+",300)])
  must "stable snapshot" (null (changes previous previous))
  must "empty snapshot" (snapshotJSON [] == TL.pack "{\"schema\":2,\"controllers\":[]}")

  -- Companion port sort order when first lane lacks port number
  let p1 = raw 10 Port "Port1" [("PortNumber", Number 1), ("locationID", Number 0x10)] []
      p2a = raw 11 Port "Port2HS" [("locationID", Number 0x05), ("UsbProtocolCompanion (3.x)", Str "IOService:/12")] []
      p2b = raw 12 Port "Port2SS" [("locationID", Number 0x20), ("PortNumber", Number 2), ("link-error-count", Number 65535)] []
      sortTree = buildTree [raw 1 Controller "Bus" [] [p2a, p1, p2b]] []
      portTitles = [title n | n <- walk sortTree, kind n == Socket]
  must "companion port sorts by group port number even when first lane lacks one" (portTitles == ["Порт 1", "Порт 2"])
  must "link-error-count 65535 formatted with limit note"
    (any (\n -> nodeID n == 11 && hasKey n "linkErrors" "0xFFFF (предельное значение)") (walk sortTree))

  -- Empty port path omitted in portFacts
  let emptyPathPort = Raw 13 Port "NoPath" "AppleUSB30XHCIARMPort" "" Map.empty []
      emptyPathTree = buildTree [raw 1 Controller "Bus" [] [emptyPathPort]] []
  must "empty path omitted in portFacts"
    (all (\n -> nodeID n /= 13 || not (any ((== "path") . factKey) (facts n))) (walk emptyPathTree))

  -- factKey-based filtering via detailsText
  let storageOut = detailsText ((`elem` ["bsdName", "mediaSize", "mediaContent", "writable"]) . factKey) forest
      networkOut = detailsText ((`elem` ["networkInterface", "mtu", "ethernetSpeed", "linkStatus", "macAddress"]) . factKey) forest
  must "factKey storage filtering includes disk20 and excludes en9"
    ("disk20" `isInfixOf` storageOut && not ("en9" `isInfixOf` storageOut))
  must "factKey network filtering includes en9 and excludes disk20"
    ("en9" `isInfixOf` networkOut && not ("disk20" `isInfixOf` networkOut))

  -- DeviceIdentity JSON (populated vs null fields) & negative bcdUSB guard
  let fullDev = dev 301 "Full" [("locationID", Number 0x03100000), ("kUSBSerialNumberString", Str "SN-42"), ("bcdUSB", Number 0x0320)] []
      sparseDev = raw 302 Device "Sparse" [("bcdUSB", Number (-1))] []
      idTree = buildTree [raw 1 Controller "Bus" [] [fullDev, sparseDev]] []
      idJson = TL.unpack (snapshotJSON idTree)
  must "DeviceIdentity JSON populates locationID, vendorProduct, serial"
    ("\"locationID\":51380224,\"vendorProduct\":\"0001:0002\",\"serial\":\"SN-42\"" `isInfixOf` idJson)
  must "DeviceIdentity JSON emits nulls when optional fields absent"
    ("\"locationID\":null,\"vendorProduct\":null,\"serial\":null" `isInfixOf` idJson)
  must "negative bcdUSB does not emit 0x-..."
    (any (\n -> nodeID n == 302 && hasKey n "usbVersion" "-1") (walk idTree))

  -- Nested hubs (Hub -> Port -> Hub -> Port -> Device)
  let leaf = dev 404 "Leaf" [] []
      innerPort = raw 403 Port "InnerPort" [("PortNumber", Number 1)] [leaf]
      innerHub = raw 402 Device "InnerHub" [] [innerPort]
      outerPort = raw 401 Port "OuterPort" [("PortNumber", Number 1)] [innerHub]
      outerHub = dev 400 "OuterHub" [("bDeviceClass", Number 9)] [outerPort]
      nestedNodes = walk (buildTree [raw 1 Controller "Bus" [] [outerHub]] [])
  must "nested hubs classify both hubs and preserve hierarchy"
    (map (\n -> (nodeID n, kind n)) nestedNodes == [(1,Bus),(400,Hub),(401,Socket),(402,Hub),(403,Socket),(404,Peripheral)])

  -- Network IOLinkStatus bitmask & IOMACAddress
  let netActive = raw 501 Network "en1" [("BSD Name", Str "en1"), ("IOLinkStatus", Number 3), ("IOMACAddress", Bytes (BS.pack [0xAA,0xBB,0xCC,0xDD,0xEE,0x01]))] []
      netDown   = raw 502 Network "en2" [("BSD Name", Str "en2"), ("IOLinkStatus", Number 1), ("IOMACAddress", Bytes (BS.pack [0xAA,0xBB]))] []
      netUnk    = raw 503 Network "en3" [("BSD Name", Str "en3"), ("IOLinkStatus", Number 0)] []
      netDev    = dev 500 "NIC" [] [netActive, netDown, netUnk]
      netNodes  = walk (buildTree [raw 1 Controller "Bus" [] [netDev]] [])
      nicFacts  = concatMap facts (filter ((== 500) . nodeID) netNodes)
  must "IOLinkStatus bitmask renders active/down and omits invalid"
    (any (\f -> (factKey f, value f) == ("linkStatus", "Активен")) nicFacts
     && any (\f -> (factKey f, value f) == ("linkStatus", "Отключён")) nicFacts
     && length (filter ((== "linkStatus") . factKey) nicFacts) == 2)
  must "IOMACAddress formats 6-byte MAC and ignores malformed length"
    (filter ((== "macAddress") . factKey) nicFacts == [Fact "macAddress" "Сеть · en1" "MAC" "AA:BB:CC:DD:EE:01"])

  let catalog = parseCatalog (T.pack (unlines
        ["/* header */", "\"Порт %@\" = \"Port %@\";", "\"Сеть · %@\" = \"Network · %@\";",
         "\"Интерфейс\" = \"Interface\";", "\"Активен\" = \"Active\";", "\"По интерфейсам · %@\" = \"By interface · %@\";"]))
      named = dev 600 "Активен" [("bDeviceClass", Number 0)] [netActive]
      english = walk (map (localize catalog) (buildTree [raw 1 Controller "Bus" [] [p1, named]] []))
      englishFacts = concatMap facts english
  must "catalog translates port titles and keeps device names"
    ([title n | n <- english, kind n /= Bus] == ["Port 1", "Активен"])
  must "catalog translates sections, labels and known values"
    (Fact "networkInterface" "Network · en1" "Interface" "en1" `elem` englishFacts
     && any (\f -> (factKey f, value f) == ("linkStatus", "Active")) englishFacts
     && any (\f -> (factKey f, value f) == ("deviceClass", "By interface · 0x00")) englishFacts)
  must "empty catalog keeps source strings" (map (localize (parseCatalog T.empty)) forest == forest)

  putStrLn "OK · topology, connector, speed, attribution, hotplug, JSON, edge cases"
