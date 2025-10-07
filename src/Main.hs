import Blarney
import Blarney.Queue
import Blarney.Option
import System.Environment
import Blarney.Arbiter
import Blarney.Utils
import Blarney.Ehr
import Blarney.ADT
import Blarney.SourceSink
import Blarney.Stmt

import qualified Spi

import Uart
import qualified Oled

data Printer =
  Printer
    { canDisplay :: Bit 1
    , displayLower :: Bit 5 -> Action ()
    , displayUpper :: Bit 5 -> Action ()
    , displayHexa :: Bit 4 -> Action ()
    , displayBeginLine :: Action ()
    , displayNewLine :: Action ()}

makePrinter :: Module (Printer, Source (Bit 8))
makePrinter = do
  wire :: Wire (Bit 8) <- makeWire dontCare
  queue :: Queue (Bit 8) <- makeQueue

  return
    ( Printer
        { canDisplay= queue.notFull
        , displayLower= \ alpha -> do
            queue.enq (zeroExtend alpha + fromAscii 'a')
        , displayUpper= \ alpha -> do
            queue.enq (zeroExtend alpha + fromAscii 'A')
        , displayBeginLine= queue.enq 10
        , displayNewLine= queue.enq 13
        , displayHexa= \ hexa -> do
            if (hexa .<. 10) then do
              queue.enq (zeroExtend hexa + fromAscii '0')
            else do
              queue.enq (zeroExtend (hexa-10) + fromAscii 'a')}
    , toSource queue)
  where
    fromAscii :: Char -> Bit 8
    fromAscii = constant . toInteger . fromEnum


makeTestNexys :: Bit 1 -> Module (Bit 1)
makeTestNexys rx = do
  uartIn <- makeRxUart 720 rx
  (printer, uartOut) <- makePrinter

  cycle :: Reg (Bit 32) <- makeReg 0
  always (cycle <== cycle.val + 1)

  tx <- makeTxUart 720 (toSource uartOut)

  ram :: RAM (Bit 12) (Bit 32) <- makeRAMInit "Mem.hex"
  index :: Reg (Bit 8) <- makeReg ones

  let printBit8 :: Bit 8 -> Stmt () = \ x -> do
        wait printer.canDisplay
        action (printer.displayHexa (upper x))
        wait printer.canDisplay
        action (printer.displayHexa (lower x))

  let printBit32 :: Bit 32 -> Stmt () = \ x -> do
        printBit8 (slice @31 @24 x)
        printBit8 (slice @23 @16 x)
        printBit8 (slice @15 @8 x)
        printBit8 (slice @7 @0 x)

  let printNewLine :: Stmt () = do
        wait printer.canDisplay
        action printer.displayBeginLine
        wait printer.canDisplay
        action printer.displayNewLine

  always do
    ram.load (zeroExtend index.val)

  runStmt do
    tick
    while true do
      wait (slice @24 @0 cycle.val === 0)
      action (index <== index.val + 1)
      printBit8 index.val
      printNewLine
      printBit32 ram.out
      printNewLine
      printNewLine


  return tx

main :: IO ()
main = do
  args <- getArgs
  if | "--simulate" `elem` args -> do
        pure ()
     | otherwise -> do
       writeVerilogModule makeTestNexys "Core" "Verilog/"
