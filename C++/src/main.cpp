#include <iostream>
using namespace std;
extern "C" {
    int calc();
}

int main() {
    cout << "risultato: " << calc() << endl;
    return 0;
}